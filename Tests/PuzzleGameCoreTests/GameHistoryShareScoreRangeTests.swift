import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareScoreRangeTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testShareSummaryIncludesScoreRangeAcrossEmptySingleEqualAndFilteredStates() {
        let emptyView = GameHistorySummaryView(entries: [])
        XCTAssertNil(emptyView.shareFilteredSummaryText)

        let singleEntry = [
            GameHistoryEntry(score: 1024, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false, bestCombo: 3)
        ]
        let singleView = GameHistorySummaryView(entries: singleEntry)
        XCTAssertTrue(singleView.shareFilteredSummaryText?.contains("Best: 1024 pts · Avg: 1024 pts · Range 1024 pts") == true)

        let equalEntries = [
            GameHistoryEntry(score: 2048, highestTile: 2048, boardSize: 4, mode: .daily, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 2048, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true, bestCombo: 5)
        ]
        let equalView = GameHistorySummaryView(
            entries: equalEntries,
            selectedFilter: .daily,
            selectedSortOrder: .highestScore
        )
        let equalExpected = [
            "Puzzle History — Daily · Sorted by Top Score",
            "Record: 2W 0L (100% Win Rate)",
            "Best: 2048 pts · Avg: 2048 pts · Range 2048 pts",
            "Max Tile: 2048 · Best Combo: 5 · Avg Combo: 5",
            "Modes: Daily 2",
            "Sizes: 4×4 1 · 5×5 1",
            "Tiles: 2048 ×2"
        ].joined(separator: "\n")
        XCTAssertEqual(equalView.shareFilteredSummaryText, equalExpected)

        let copiedView = GameHistorySummaryView(
            entries: equalEntries,
            selectedFilter: .daily,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: equalExpected
        )
        XCTAssertTrue(copiedView.isCurrentSummaryCopied)
        XCTAssertEqual(copiedView.shareButtonTitle, "Copied")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testShareSummaryRangeUpdatesWhenBoardSizeFilterChanges() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 256, boardSize: 4, mode: .classic, didWin: false, bestCombo: 1),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 3200, highestTile: 4096, boardSize: 5, mode: .classic, didWin: true, bestCombo: 6)
        ]

        let allClassic = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        let fourByFour = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour
        )
        XCTAssertTrue(allClassic.shareFilteredSummaryText?.contains("Range 400–3200 pts") == true)
        XCTAssertTrue(fourByFour.shareFilteredSummaryText?.contains("Range 400–1800 pts") == true)

        let staleCopy = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            lastSharedSummaryText: allClassic.shareFilteredSummaryText
        )
        XCTAssertFalse(staleCopy.isCurrentSummaryCopied)
    }
    #endif
}
