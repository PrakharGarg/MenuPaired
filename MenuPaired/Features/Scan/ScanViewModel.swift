import SwiftUI

enum ScanStep {
    case captureFood
    case selectFoodItems
    case captureWine
    case ready
}

@MainActor
final class ScanViewModel: ObservableObject {
    @Published var step: ScanStep = .captureFood
    @Published var isProcessing = false
    @Published var error: String?

    @Published var foodMenuLines: [String] = []
    @Published var selectedFoodItems: [String] = []
    @Published var wineMenuLines: [String] = []

    /// OCR lines grouped into single dish strings (name + description joined).
    var groupedFoodLines: [String] {
        MenuItemParser.group(foodMenuLines)
    }

    /// The food items actually sent to Claude — selected subset, or all grouped lines if skipped.
    var effectiveFoodItems: [String] {
        selectedFoodItems.isEmpty ? groupedFoodLines : selectedFoodItems
    }

    private let ocrService = MenuOCRService()

    func process(image: UIImage, as type: MenuType) async {
        isProcessing = true
        error = nil

        do {
            let lines = try await ocrService.recognizeText(in: image)
            switch type {
            case .food:
                foodMenuLines = lines
                step = .selectFoodItems
            case .wine:
                wineMenuLines = lines
                step = .ready
            }
        } catch {
            self.error = error.localizedDescription
        }

        isProcessing = false
    }

    func confirmFoodSelection(_ items: [String]) {
        selectedFoodItems = items
        step = .captureWine
    }

    func skipFoodSelection() {
        selectedFoodItems = []
        step = .captureWine
    }

    func reset() {
        step = .captureFood
        foodMenuLines = []
        selectedFoodItems = []
        wineMenuLines = []
        error = nil
    }
}
