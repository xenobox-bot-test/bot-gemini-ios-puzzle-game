import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareAverageComboTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilShareSummaryWithAverageCombo() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertNil(view.shareFilteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testShareSummaryIncludesAverageComboAcrossSingleMixedAndNegativeEntries() {
        let single = GameHistoryEntry(score: 900, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 3)
        let singleView = GameHistorySummaryView(entries: [single])
        XCTAssertTrue(singleView.shareFilteredSummaryText?.contains("Best Combo: 3 · Avg Combo: 3") == true)

        let entries = [
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: -4),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true, bestCombo: 6)
        ]

        let allView = GameHistorySummaryView(entries: entries, selectedSortOrder: .highestScore)
        let expectedAll = allView.shareFilteredSummaryText ?? ""
        XCTAssertTrue(expectedAll.contains("Max Tile: 2048 · Best Combo: 6 · Avg Combo: 3"))

        let copiedView = GameHistorySummaryView(
            entries: entries,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: expectedAll
        )
        XCTAssertTrue(copiedView.isCurrentSummaryCopied)
        XCTAssertEqual(copiedView.shareButtonTitle, "Copied")

        let dailyView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .daily,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: expectedAll
        )
        XCTAssertFalse(dailyView.isCurrentSummaryCopied)
        XCTAssertTrue(dailyView.shareFilteredSummaryText?.contains("Max Tile: 2048 · Best Combo: 6 · Avg Combo: 6") == true)
    }
    #endif
}
