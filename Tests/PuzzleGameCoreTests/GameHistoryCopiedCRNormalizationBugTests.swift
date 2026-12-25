import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedCRNormalizationBugTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testStandaloneCarriageReturnsMatchCopiedStateAndAccessibilityLabel() {
        let entries = [
            GameHistoryEntry(score: 1400, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 900, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let baseView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            selectedSortOrder: .highestScore
        )
        let summary = baseView.shareFilteredSummaryText ?? ""
        let crSummary = "  " + summary.replacingOccurrences(of: "\n", with: "\r") + "\r  "

        let copiedView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: crSummary
        )
        XCTAssertTrue(copiedView.isCurrentSummaryCopied)
        XCTAssertEqual(copiedView.shareButtonTitle, "Copied")
        XCTAssertEqual(
            copiedView.shareButtonAccessibilityLabel,
            "Filtered history summary copied, Classic, 4×4, sorted by Top Score"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRecordSharedHistorySummaryNormalizesCRAndIgnoresBlankCR() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 456)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.recordSharedHistorySummary("\r\r   \r")
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)

        viewModel.recordSharedHistorySummary("Line 1\rLine 2\r\nLine 3\r")
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, "Line 1\nLine 2\nLine 3")
    }
    #endif
}
