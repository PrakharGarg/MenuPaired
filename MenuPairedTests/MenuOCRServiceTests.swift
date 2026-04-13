import XCTest
@testable import MenuPaired

final class MenuOCRServiceTests: XCTestCase {

    func testRecognizeTextReturnsLinesForValidImage() async throws {
        // Create a simple test image with text drawn into it
        let image = makeTextImage("Grilled Salmon\nCaesar Salad\nFilet Mignon")
        let service = MenuOCRService()
        let lines = try await service.recognizeText(in: image)
        XCTAssertFalse(lines.isEmpty, "Expected OCR to return at least one line")
    }

    func testRecognizeTextThrowsForInvalidImage() async {
        let emptyImage = UIImage()
        let service = MenuOCRService()
        do {
            _ = try await service.recognizeText(in: emptyImage)
            XCTFail("Expected an error for an image with no CGImage backing")
        } catch MenuOCRService.OCRError.invalidImage {
            // Expected
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    // MARK: - Helpers

    private func makeTextImage(_ text: String) -> UIImage {
        let size = CGSize(width: 400, height: 200)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18),
                .foregroundColor: UIColor.black
            ]
            text.draw(at: CGPoint(x: 10, y: 10), withAttributes: attrs)
        }
    }
}
