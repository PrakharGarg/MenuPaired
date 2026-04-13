import Foundation

@MainActor
final class PairingViewModel: ObservableObject {
    @Published var pairings: [PairingResult] = []
    @Published var isLoading = true
    @Published var error: String?

    private let pairingService = PairingService()

    func fetchPairings(foodItems: [String], wineItems: [String]) async {
        isLoading = true
        error = nil

        do {
            pairings = try await pairingService.getPairings(
                foodItems: foodItems,
                wineItems: wineItems
            )
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }
}
