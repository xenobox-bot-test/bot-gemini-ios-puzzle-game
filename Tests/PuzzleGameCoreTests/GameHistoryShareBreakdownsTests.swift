import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareBreakdownsTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilShareSummaryWithBreakdowns() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertNil(view.shareFilteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSingleEntryIncludesModeAndBoardSizeBreakdowns() {
        let entry = GameHistoryEntry(score: 900, highestTile: 512, boardSize: 6, mode: .endless, didWin: false, bestCombo: 2)
        let view = GameHistorySummaryView(entries: [entry])
        let expected = [
            "Puzzle History — All",
            "Record: 0W 1L (0% Win Rate)",
            "Best: 900 pts · Avg: 900 pts · Range 900 pts",
            "Max Tile: 512 · Best Combo: 2 · Avg Combo: 2",
            "Modes: Endless 1",
            "Sizes: 6×6 1",
            "Tiles: 512 ×1"
        ].joined(separator: "\n")
        XCTAssertEqual(view.shareFilteredSummaryText, expected)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMixedModesAndCustomSizesIncludeSortedBreakdownsAndTrackCopiedState() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 256, boardSize: 6, mode: .classic, didWin: false, bestCombo: 1),
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 3, mode: .daily, didWin: true, bestCombo: 3),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .endless, didWin: true, bestCombo: 5),
            GameHistoryEntry(score: 1000, highestTile: 1024, boardSize: 6, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let allView = GameHistorySummaryView(entries: entries, selectedSortOrder: .highestScore)
        let expectedAll = [
            "Puzzle History — All · Sorted by Top Score",
            "Record: 2W 2L (50% Win Rate)",
            "Best: 1800 pts · Avg: 1100 pts · Range 400–1800 pts",
            "Max Tile: 2048 · Best Combo: 5 · Avg Combo: 3",
            "Modes: Classic 2 · Daily 1 · Endless 1",
            "Sizes: 3×3 1 · 4×4 1 · 6×6 2",
            "Tiles: 2048 ×2 · 1024 ×1 · 256 ×1"
        ].joined(separator: "\n")
        XCTAssertEqual(allView.shareFilteredSummaryText, expectedAll)

        let copiedView = GameHistorySummaryView(
            entries: entries,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: expectedAll
        )
        XCTAssertTrue(copiedView.isCurrentSummaryCopied)
        XCTAssertEqual(copiedView.shareButtonTitle, "Copied")

        let filteredView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: expectedAll
        )
        XCTAssertFalse(filteredView.isCurrentSummaryCopied)
        XCTAssertEqual(filteredView.shareButtonTitle, "Share Summary")
        XCTAssertTrue(filteredView.shareFilteredSummaryText?.contains("Modes: Classic 2") == true)
        XCTAssertTrue(filteredView.shareFilteredSummaryText?.contains("Sizes: 6×6 2") == true)
    }
    #endif
}
