import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedAccessibilityTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilitySummaryIncludesCopiedStateWhenMatched() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let defaultView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(defaultView.accessibilitySummary, "Recent Games, All, 2 games")

        let copiedView = GameHistorySummaryView(
            entries: entries,
            lastSharedSummaryText: defaultView.shareFilteredSummaryText
        )
        XCTAssertEqual(copiedView.accessibilitySummary, "Recent Games, All, 2 games, summary copied")

        let copiedSortedView = GameHistorySummaryView(
            entries: entries,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: defaultView.shareFilteredSummaryText
        )
        XCTAssertEqual(
            copiedSortedView.accessibilitySummary,
            "Recent Games, All, 2 games, sorted by Top Score, summary copied"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testNewGameHistoryEntryClearsLastSharedHistorySummaryText() {
        let store = InMemoryGameStateStore()
        let statisticsStore = InMemoryGameStatisticsStore()
        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 442),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let summary = "Puzzle History — All\nRecord: 1W 0L (100% Win Rate)"

        viewModel.recordSharedHistorySummary(summary)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)

        let endedBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 320)
        try? store.save(GameSession(board: endedBoard, bestScore: 320))
        let updatedCoordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 442),
            statisticsStore: statisticsStore
        )
        let updatedViewModel = PuzzleGameViewModel(coordinator: updatedCoordinator)
        updatedViewModel.recordSharedHistorySummary(summary)
        updatedViewModel.send(.startNewGame)
        XCTAssertNil(updatedViewModel.lastSharedHistorySummaryText)
    }
    #endif
}
