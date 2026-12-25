import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilHighestTileBreakdown() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertNil(view.filteredHighestTileBreakdownText)
        XCTAssertNil(view.filteredHighestTileBreakdownAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHighestTileBreakdownSortsDescendingAndRespondsToFilters() {
        let entries = [
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 2400, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredHighestTileBreakdownText, "2048 ×2 · 1024 ×1 · 512 ×1")
        XCTAssertEqual(
            allView.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 2 games, 1024 1 game, 512 1 game"
        )
        XCTAssertTrue(allView.shareFilteredSummaryText?.contains("Tiles: 2048 ×2 · 1024 ×1 · 512 ×1") == true)

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredHighestTileBreakdownText, "2048 ×1 · 512 ×1")
        XCTAssertEqual(
            classicView.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 1 game, 512 1 game"
        )

        let emptyDailyFour = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .daily,
            selectedBoardSizeFilter: .fourByFour
        )
        XCTAssertNil(emptyDailyFour.filteredHighestTileBreakdownText)
        XCTAssertNil(emptyDailyFour.filteredHighestTileBreakdownAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDecodedNegativeHighestTileClampsToZeroInBreakdown() throws {
        let json = """
        {
          "id": "00000000-0000-0000-0000-000000000461",
          "score": 100,
          "highestTile": -256,
          "boardSize": 4,
          "mode": "classic",
          "didWin": false,
          "bestCombo": 1,
          "finishedAt": 0
        }
        """
        let entry = try JSONDecoder().decode(GameHistoryEntry.self, from: Data(json.utf8))
        let view = GameHistorySummaryView(entries: [entry])
        XCTAssertEqual(view.filteredHighestTileBreakdownText, "0 ×1")
        XCTAssertEqual(view.filteredHighestTileBreakdownAccessibilityText, "Filtered highest tiles, 0 1 game")
    }
    #endif
}
