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

    // Lines stored per-photo so individual photos can be discarded by index.
    @Published private var foodPhotoLines: [[String]] = []
    @Published private var winePhotoLines: [[String]] = []
    @Published var selectedFoodItems: [String] = []

    var foodMenuLines: [String] { foodPhotoLines.flatMap { $0 } }
    var wineMenuLines: [String] { winePhotoLines.flatMap { $0 } }
    var foodPhotoCount: Int { foodPhotoLines.count }
    var winePhotoCount: Int { winePhotoLines.count }

    var groupedFoodLines: [String] {
        MenuItemParser.group(foodMenuLines)
    }

    var effectiveFoodItems: [String] {
        selectedFoodItems.isEmpty ? groupedFoodLines : selectedFoodItems
    }

    private let ocrService = MenuOCRService()

    /// Process one or more images via OCR. Keeps `isProcessing` true for the full batch.
    func processPhotos(_ images: [UIImage], as type: MenuType) async {
        guard !images.isEmpty else { return }
        isProcessing = true
        error = nil
        for image in images {
            do {
                let lines = try await ocrService.recognizeText(in: image)
                switch type {
                case .food:  foodPhotoLines.append(lines)
                case .wine:  winePhotoLines.append(lines)
                }
            } catch {
                self.error = error.localizedDescription
            }
        }
        isProcessing = false
    }

    /// Remove a photo's OCR lines by index. The caller is responsible for removing
    /// the matching thumbnail from the view's thumbnail array at the same index.
    func discardPhoto(at index: Int, for type: MenuType) {
        switch type {
        case .food:
            guard index < foodPhotoLines.count else { return }
            foodPhotoLines.remove(at: index)
        case .wine:
            guard index < winePhotoLines.count else { return }
            winePhotoLines.remove(at: index)
        }
    }

    func finalizeFoodCapture() {
        guard foodPhotoCount > 0, !isProcessing else { return }
        step = .selectFoodItems
    }

    func finalizeWineCapture() {
        guard winePhotoCount > 0, !isProcessing else { return }
        step = .ready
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
        foodPhotoLines = []
        selectedFoodItems = []
        winePhotoLines = []
        error = nil
    }
}
