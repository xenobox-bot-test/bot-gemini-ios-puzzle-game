import XCTest
@testable import PuzzleGameCore

final class GameHistoryNegativeComboAndTileInvariantTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDecodedNegativeHighestTileAndBestComboAreClampedToZero() throws {
        let json = """
        {
          "id": "00000000-0000-0000-0000-000000000460",
          "score": -200,
          "highestTile": -128,
          "boardSize": 4,
          "mode": "classic",
          "didWin": false,
          "bestCombo": -5,
          "finishedAt": 0
        }
        """
        let entry = try JSONDecoder().decode(GameHistoryEntry.self, from: Data(json.utf8))
        let view = GameHistorySummaryView(entries: [entry])

        XCTAssertEqual(view.filteredHighestTile, 0)
        XCTAssertEqual(view.filteredBestCombo, 0)
        XCTAssertEqual(view.filteredAverageCombo, 0)
        XCTAssertGreaterThanOrEqual(view.filteredBestCombo, view.filteredAverageCombo)
        XCTAssertTrue(view.shareFilteredSummaryText?.contains("Max Tile: 0 · Best Combo: 0 · Avg Combo: 0") == true)
    }
    #endif
}
