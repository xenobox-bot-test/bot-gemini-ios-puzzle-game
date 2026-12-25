import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedFeedbackTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCopiedFeedbackMatchesCurrentShareSummary() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4)
        ]

        let initialView = GameHistorySummaryView(entries: entries, onShareSummary: { _ in })
        XCTAssertFalse(initialView.isCurrentSummaryCopied)
        XCTAssertEqual(initialView.shareButtonTitle, "Share Summary")
        XCTAssertEqual(initialView.shareButtonAccessibilityLabel, "Share filtered history summary")

        let mismatchedView = GameHistorySummaryView(
            entries: entries,
            lastSharedSummaryText: "Puzzle History — Classic\nRecord: 0W 1L (0% Win Rate)",
            onShareSummary: { _ in }
        )
        XCTAssertFalse(mismatchedView.isCurrentSummaryCopied)
        XCTAssertEqual(mismatchedView.shareButtonTitle, "Share Summary")

        let copiedView = GameHistorySummaryView(
            entries: entries,
            lastSharedSummaryText: initialView.shareFilteredSummaryText,
            onShareSummary: { _ in }
        )
        XCTAssertTrue(copiedView.isCurrentSummaryCopied)
        XCTAssertEqual(copiedView.shareButtonTitle, "Copied")
        XCTAssertEqual(copiedView.shareButtonAccessibilityLabel, "Filtered history summary copied")

        let emptyView = GameHistorySummaryView(
            entries: [],
            lastSharedSummaryText: initialView.shareFilteredSummaryText,
            onShareSummary: { _ in }
        )
        XCTAssertFalse(emptyView.isCurrentSummaryCopied)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenPropagatesLastSharedHistorySummaryText() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 441)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertNil(screen.makeRootView().lastSharedHistorySummaryText)

        let summary = "Puzzle History — All\nRecord: 1W 0L (100% Win Rate)"
        viewModel.recordSharedHistorySummary(summary)
        XCTAssertEqual(screen.makeRootView().lastSharedHistorySummaryText, summary)

        viewModel.selectHistoryFilter(.classic)
        XCTAssertNil(screen.makeRootView().lastSharedHistorySummaryText)
    }
    #endif
}
