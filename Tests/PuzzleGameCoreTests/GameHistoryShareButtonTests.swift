import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareButtonTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testShareSummaryButtonVisibilityAndTrigger() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4)
        ]

        let withoutHandler = GameHistorySummaryView(entries: entries)
        XCTAssertFalse(withoutHandler.shouldShowShareSummaryButton)

        var captured: [String] = []
        let emptyView = GameHistorySummaryView(entries: [], onShareSummary: { captured.append($0) })
        XCTAssertFalse(emptyView.shouldShowShareSummaryButton)
        emptyView.triggerShareSummary()
        XCTAssertTrue(captured.isEmpty)

        let hiddenView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .endless,
            onShareSummary: { captured.append($0) }
        )
        XCTAssertFalse(hiddenView.shouldShowShareSummaryButton)
        hiddenView.triggerShareSummary()
        XCTAssertTrue(captured.isEmpty)

        let activeView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            onShareSummary: { captured.append($0) }
        )
        XCTAssertTrue(activeView.shouldShowShareSummaryButton)
        activeView.triggerShareSummary()
        XCTAssertEqual(captured, [activeView.shareFilteredSummaryText ?? ""])
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndScreenWireShareHistorySummary() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 439)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        var externalSharedText: String?
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            onShareHistorySummary: { externalSharedText = $0 }
        )
        let rootView = screen.makeRootView()

        let sample = "Puzzle History — All\nRecord: 1W 0L (100% Win Rate)"
        rootView.onShareHistorySummary?(sample)

        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, sample)
        XCTAssertEqual(externalSharedText, sample)

        viewModel.resetGameStatistics()
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)
    }
    #endif
}
