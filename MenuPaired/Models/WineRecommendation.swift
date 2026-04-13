struct WineRecommendation: Codable, Identifiable {
    var id: String { name }
    let name: String
    let reason: String
    let dinnerCourse: String
    let isFlowPick: Bool
}
