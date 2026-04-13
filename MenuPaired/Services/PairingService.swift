import Foundation

final class PairingService {

    private let apiKey: String
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-sonnet-4-6"

    init(apiKey: String = AppConfig.claudeAPIKey) {
        self.apiKey = apiKey
    }

    /// Calls the Claude API and returns pairing suggestions for each food item.
    func getPairings(foodItems: [String], wineItems: [String]) async throws -> PairingResponse {
        let requestBody = buildRequestBody(foodItems: foodItems, wineItems: wineItems)
        let data = try JSONSerialization.data(withJSONObject: requestBody)

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.httpBody = data
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("prompt-caching-2024-07-31", forHTTPHeaderField: "anthropic-beta")

        let (responseData, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PairingError.networkError
        }

        guard httpResponse.statusCode == 200 else {
            let body = String(data: responseData, encoding: .utf8) ?? ""
            throw PairingError.apiError("Status \(httpResponse.statusCode): \(body)")
        }

        return try parseResponse(responseData)
    }

    // MARK: - Private

    private func buildRequestBody(foodItems: [String], wineItems: [String]) -> [String: Any] {
        let systemText = """
        You are an expert sommelier. Given a list of food dishes (in the order they will be eaten) \
        and available wines, recommend the best wine pairings for each dish. \
        Always respond with valid JSON only — no markdown, no commentary. \
        The JSON must be an object matching this schema exactly:
        {"tagline": "string", "pairings": [{"dish": "string", "recommendations": [{"name": "string", "reason": "string", "dinnerCourse": "string", "isFlowPick": bool}]}]}

        Rules:
        - "tagline": a single evocative sentence (max 20 words) describing the character or mood of this \
        specific wine journey — e.g. "A sun-drenched Iberian afternoon, from crisp cava to aged Tempranillo." \
        It should be unique to the actual dishes and wines selected, never generic.
        - Provide 1-3 recommendations per dish. Only recommend wines from the provided wine list.
        - For "dinnerCourse", use one of: "Aperitif", "First Course", "Second Course", "Main Course", "Cheese Course", "Dessert", or "Any Course".
        - Mark exactly one recommendation per dish as "isFlowPick": true. All others must be "isFlowPick": false.
        - The flow picks across all dishes must form a coherent dinner progression — moving from lighter, \
        fresher, or sparkling wines early in the meal toward fuller-bodied, richer, or sweeter wines later. \
        Each flow pick should naturally lead into the next, building a seamless journey through the dinner.
        """

        let userText = """
        Food items:
        \(foodItems.map { "- \($0)" }.joined(separator: "\n"))

        Available wines:
        \(wineItems.map { "- \($0)" }.joined(separator: "\n"))

        Respond with JSON only.
        """

        return [
            "model": model,
            "max_tokens": 2048,
            "system": [
                [
                    "type": "text",
                    "text": systemText,
                    "cache_control": ["type": "ephemeral"]
                ]
            ],
            "messages": [
                ["role": "user", "content": userText]
            ]
        ]
    }

    private func parseResponse(_ data: Data) throws -> PairingResponse {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String else {
            throw PairingError.decodingError
        }

        // Strip any accidental markdown fences
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = cleaned.data(using: .utf8) else {
            throw PairingError.decodingError
        }

        do {
            return try JSONDecoder().decode(PairingResponse.self, from: jsonData)
        } catch {
            throw PairingError.decodingError
        }
    }

    enum PairingError: Error, LocalizedError {
        case networkError
        case decodingError
        case apiError(String)

        var errorDescription: String? {
            switch self {
            case .networkError: return "Network error. Please check your connection."
            case .decodingError: return "Could not parse pairing suggestions."
            case .apiError(let msg): return "API error: \(msg)"
            }
        }
    }
}
