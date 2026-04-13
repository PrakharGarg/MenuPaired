struct PairingResult: Codable, Identifiable {
    var id: String { dish }
    let dish: String
    let recommendations: [WineRecommendation]
}
