import XCTest
@testable import PuzzleGameCore

final class GameHistoryIntegrationTests: XCTestCase {
    func testViewModelRecentGamesTracksRecordedGamesAndClearsOnReset() throws {
        let suiteName = "GameHistoryIntegrationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let statisticsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        let stateStore = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 4096)
        try stateStore.save(GameSession(board: wonBoard, bestScore: 4096))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 141),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertEqual(viewModel.recentGames.count, 1)
        XCTAssertEqual(viewModel.recentGames[0].score, 4096)
        XCTAssertEqual(viewModel.recentGames[0].highestTile, 2048)
        XCTAssertEqual(viewModel.recentGames[0].boardSize, 4)
        XCTAssertEqual(viewModel.recentGames[0].mode, .classic)
        XCTAssertTrue(viewModel.recentGames[0].didWin)

        viewModel.resetGameStatistics()
        XCTAssertTrue(viewModel.recentGames.isEmpty)
        XCTAssertTrue(statisticsStore.load().recentGames.isEmpty)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScreenWiresRecentGamesIntoRootViewAndRespectsOptionalDefault() throws {
        let stateStore = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2560)
        try stateStore.save(GameSession(board: wonBoard, bestScore: 2560))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 142)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertTrue(screen.makeRootView().shouldShowGameHistory)
        XCTAssertEqual(screen.makeRootView().recentGames, viewModel.recentGames)
        XCTAssertEqual(screen.makeRootView().recentGames?.count, 1)
        XCTAssertEqual(screen.makeRootView().recentGames?.first?.score, 2560)

        viewModel.resetGameStatistics()
        XCTAssertTrue(screen.makeRootView().shouldShowGameHistory)
        XCTAssertEqual(screen.makeRootView().recentGames, [])

        let defaultRootView = PuzzleRootView(
            state: viewModel.rootState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(defaultRootView.shouldShowGameHistory)
        XCTAssertNil(defaultRootView.recentGames)
    }
    #endif
}
