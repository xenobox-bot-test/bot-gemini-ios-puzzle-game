import XCTest
@testable import PuzzleGameCore

final class GameHistoryRecordAndShareTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilRecordAndShareText() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertEqual(view.filteredLossCount, 0)
        XCTAssertNil(view.filteredRecordText)
        XCTAssertNil(view.filteredRecordAccessibilityText)
        XCTAssertNil(view.shareFilteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredRecordTextAndAccessibilityReflectMixedResults() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true, bestCombo: 5)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredLossCount, 1)
        XCTAssertEqual(allView.filteredRecordText, "2W 1L")
        XCTAssertEqual(allView.filteredRecordAccessibilityText, "2 wins, 1 loss")

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredRecordText, "1W 1L")
        XCTAssertEqual(classicView.filteredRecordAccessibilityText, "1 win, 1 loss")

        let dailyView = GameHistorySummaryView(entries: entries, selectedFilter: .daily, selectedBoardSizeFilter: .fiveByFive)
        XCTAssertEqual(dailyView.filteredRecordText, "1W 0L")
        XCTAssertEqual(dailyView.filteredRecordAccessibilityText, "1 win, 0 losses")

        let emptyEndless = GameHistorySummaryView(entries: entries, selectedFilter: .endless)
        XCTAssertNil(emptyEndless.filteredRecordText)
        XCTAssertNil(emptyEndless.shareFilteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testShareFilteredSummaryTextIncludesFilterAndStats() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let view = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour
        )
        let expected = [
            "Puzzle History — Classic (4×4)",
            "Record: 1W 1L (50% Win Rate)",
            "Best: 1200 pts · Avg: 1000 pts · Range 800–1200 pts",
            "Max Tile: 2048 · Best Combo: 4 · Avg Combo: 3",
            "Modes: Classic 2",
            "Sizes: 4×4 2",
            "Tiles: 2048 ×1 · 512 ×1"
        ].joined(separator: "\n")
        XCTAssertEqual(view.shareFilteredSummaryText, expected)
    }
    #endif
}
