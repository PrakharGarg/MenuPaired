/// Groups raw OCR lines from a restaurant menu into single dish strings.
/// Menus typically have a dish name (often ending with a price like "• 15")
/// followed by a description on the next line. This pairs them.
enum MenuItemParser {

    static func group(_ lines: [String]) -> [String] {
        var result: [String] = []
        var i = 0
        while i < lines.count {
            let line = lines[i]
            let nextLine = i + 1 < lines.count ? lines[i + 1] : nil

            if looksLikeDishName(line), let next = nextLine, !looksLikeDishName(next) {
                result.append("\(line) — \(next)")
                i += 2
            } else {
                result.append(line)
                i += 1
            }
        }
        return result
    }

    /// A line is treated as a dish name if it contains a price marker like "• 15" or "€15".
    private static func looksLikeDishName(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        // Matches: "• 25", "•25", "€25", "$25", or a bare number at the end
        let pricePattern = /[•€$]\s*\d+|\d+\s*€|\d+\s*$/.anchorsMatchLineEndings()
        return trimmed.contains(pricePattern)
    }
}
