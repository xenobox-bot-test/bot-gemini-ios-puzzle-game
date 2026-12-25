import XCTest
@testable import PuzzleGameCore

final class GameStatisticsIntegrationTests: XCTestCase {
    func testCoordinatorRecordsFinishedGameOnceAndPersistsAcrossTransitions() {
        let stateStore = InMemoryGameStateStore()
        let statisticsStore = InMemoryGameStatisticsStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? stateStore.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 91),
            statisticsStore: statisticsStore
        )

        XCTAssertEqual(coordinator.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(coordinator.statisticsSnapshot.totalWins, 1)
        XCTAssertEqual(coordinator.statisticsSnapshot.bestScore, 2048)
        XCTAssertEqual(coordinator.statisticsSnapshot.highestTile, 2048)
        XCTAssertEqual(statisticsStore.load().totalGamesPlayed, 1)

        XCTAssertTrue(coordinator.continuePlayingEndless())
        XCTAssertEqual(coordinator.statisticsSnapshot.totalGamesPlayed, 1)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(statisticsStore.load().totalGamesPlayed, 1)

        coordinator.resetGameStatistics()
        XCTAssertEqual(coordinator.statisticsSnapshot, GameStatisticsSnapshot())
        XCTAssertEqual(statisticsStore.load(), GameStatisticsSnapshot())
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndScreenExposeStatisticsSnapshotAndReset() {
        let stateStore = InMemoryGameStateStore()
        let statisticsStore = InMemoryGameStatisticsStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 3000)
        try? stateStore.save(GameSession(board: wonBoard, bestScore: 3000))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 92),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(viewModel.statisticsSummaryText, "1 Games · 100% Win Rate · Best 3000 · Streak 1")

        let rootView = screen.makeRootView()
        XCTAssertTrue(rootView.shouldShowStatisticsSummary)
        XCTAssertEqual(rootView.statisticsSnapshot?.bestScore, 3000)

        viewModel.resetGameStatistics()
        XCTAssertEqual(viewModel.statisticsSnapshot.totalGamesPlayed, 0)
        XCTAssertEqual(statisticsStore.load().totalGamesPlayed, 0)
    }
    func testRestoringPlayableEndlessBoardDoesNotDoubleCountStatistics() {
        let stateStore = InMemoryGameStateStore()
        let statisticsStore = InMemoryGameStatisticsStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? stateStore.save(GameSession(board: wonBoard, bestScore: 2048))

        let firstCoordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 101),
            statisticsStore: statisticsStore
        )
        XCTAssertEqual(firstCoordinator.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(firstCoordinator.statisticsSnapshot.totalWins, 1)

        XCTAssertTrue(firstCoordinator.continuePlayingEndless())
        XCTAssertTrue(firstCoordinator.currentSession.board.isEndlessMode)

        let restoredCoordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 102),
            statisticsStore: statisticsStore
        )
        XCTAssertTrue(restoredCoordinator.currentSession.board.isEndlessMode)
        XCTAssertEqual(restoredCoordinator.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(restoredCoordinator.statisticsSnapshot.totalWins, 1)
        XCTAssertEqual(statisticsStore.load().totalGamesPlayed, 1)
    }
    #endif
}
