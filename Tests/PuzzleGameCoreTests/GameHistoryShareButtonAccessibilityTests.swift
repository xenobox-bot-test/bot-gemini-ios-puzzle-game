import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareButtonAccessibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testShareButtonAccessibilityLabelIncludesActiveFilterSizeAndSortContext() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let defaultView = GameHistorySummaryView(entries: entries, onShareSummary: { _ in })
        XCTAssertEqual(defaultView.shareButtonAccessibilityLabel, "Share filtered history summary")

        let filteredView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            selectedSortOrder: .highestScore,
            onShareSummary: { _ in }
        )
        XCTAssertEqual(
            filteredView.shareButtonAccessibilityLabel,
            "Share filtered history summary, Classic, 4×4, sorted by Top Score"
        )

        let copiedFilteredView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: filteredView.shareFilteredSummaryText,
            onShareSummary: { _ in }
        )
        XCTAssertEqual(
            copiedFilteredView.shareButtonAccessibilityLabel,
            "Filtered history summary copied, Classic, 4×4, sorted by Top Score"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testShareButtonAccessibilityLabelOmitsSortWhenOnlyOneEntryMatches() {
        let singleEntry = [
            GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 5, mode: .daily, didWin: true, bestCombo: 3)
        ]

        let view = GameHistorySummaryView(
            entries: singleEntry,
            selectedFilter: .daily,
            selectedBoardSizeFilter: .fiveByFive,
            selectedSortOrder: .highestScore,
            onShareSummary: { _ in }
        )
        XCTAssertEqual(view.shareButtonAccessibilityLabel, "Share filtered history summary, Daily, 5×5")

        let onlySortSingle = GameHistorySummaryView(
            entries: singleEntry,
            selectedSortOrder: .highestScore,
            onShareSummary: { _ in }
        )
        XCTAssertEqual(onlySortSingle.shareButtonAccessibilityLabel, "Share filtered history summary")
    }
    #endif
}
