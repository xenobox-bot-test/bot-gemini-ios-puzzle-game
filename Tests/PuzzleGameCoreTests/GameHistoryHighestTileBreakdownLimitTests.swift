import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownLimitTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHighestTileBreakdownTruncatesWhenExceedingLimit() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 128, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 600, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1400, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 2200, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true),
            GameHistoryEntry(score: 2600, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true)
        ]

        let view = GameHistorySummaryView(entries: entries, maxDisplayedHighestTileBuckets: 3)
        XCTAssertEqual(view.filteredHighestTileBreakdownText, "2048 ×2 · 1024 ×1 · 512 ×1 · +2 more")
        XCTAssertEqual(
            view.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 2 games, 1024 1 game, 512 1 game, and 2 more tiles"
        )
        XCTAssertTrue(
            view.shareFilteredSummaryText?.contains("Tiles: 2048 ×2 · 1024 ×1 · 512 ×1 · 256 ×1 · 128 ×1") == true
        )
        XCTAssertFalse(
            view.shareFilteredSummaryText?.contains("+2 more") == true
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHighestTileBreakdownSingularMoreLabelAndFilterInteraction() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 2400, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]

        let allView = GameHistorySummaryView(entries: entries, maxDisplayedHighestTileBuckets: 3)
        XCTAssertEqual(allView.filteredHighestTileBreakdownText, "2048 ×1 · 1024 ×1 · 512 ×1 · +1 more")
        XCTAssertEqual(
            allView.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 1 game, 1024 1 game, 512 1 game, and 1 more tile"
        )

        let classicView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            maxDisplayedHighestTileBuckets: 3
        )
        XCTAssertEqual(classicView.filteredHighestTileBreakdownText, "1024 ×1 · 512 ×1 · 256 ×1")
        XCTAssertEqual(
            classicView.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 1024 1 game, 512 1 game, 256 1 game"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testNonPositiveLimitShowsAllHighestTileBuckets() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]

        for invalidLimit in [0, -1, -5] {
            let view = GameHistorySummaryView(entries: entries, maxDisplayedHighestTileBuckets: invalidLimit)
            XCTAssertEqual(view.filteredHighestTileBreakdownText, "1024 ×1 · 512 ×1 · 256 ×1")
            XCTAssertEqual(
                view.filteredHighestTileBreakdownAccessibilityText,
                "Filtered highest tiles, 1024 1 game, 512 1 game, 256 1 game"
            )
        }
    }
    #endif
}
