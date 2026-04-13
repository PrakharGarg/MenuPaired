struct PairingResult: Codable, Identifiable {
    var id: String { dish }
    let dish: String
    let recommendations: [WineRecommendation]
}

struct PairingResponse: Codable {
    let tagline: String
    let pairings: [PairingResult]
}
