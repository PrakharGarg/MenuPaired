import XCTest
@testable import MenuPaired

final class PairingServiceTests: XCTestCase {

    func testParseValidResponse() throws {
        let json = """
        [
          {
            "dish": "Grilled Salmon",
            "recommendations": [
              {"name": "Sancerre", "reason": "Crisp acidity cuts through the richness of the fish."},
              {"name": "Chablis", "reason": "Mineral notes complement the ocean flavors."}
            ]
          },
          {
            "dish": "Filet Mignon",
            "recommendations": [
              {"name": "Cabernet Sauvignon", "reason": "Full body and tannins stand up to red meat."}
            ]
          }
        ]
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let pairings = try JSONDecoder().decode([PairingResult].self, from: data)

        XCTAssertEqual(pairings.count, 2)
        XCTAssertEqual(pairings[0].dish, "Grilled Salmon")
        XCTAssertEqual(pairings[0].recommendations.count, 2)
        XCTAssertEqual(pairings[0].recommendations[0].name, "Sancerre")
        XCTAssertEqual(pairings[1].dish, "Filet Mignon")
        XCTAssertEqual(pairings[1].recommendations[0].name, "Cabernet Sauvignon")
    }

    func testPairingResultIdentifiable() {
        let rec = WineRecommendation(name: "Sancerre", reason: "Great with fish")
        let result = PairingResult(dish: "Salmon", recommendations: [rec])
        XCTAssertEqual(result.id, "Salmon")
        XCTAssertEqual(rec.id, "Sancerre")
    }
}
