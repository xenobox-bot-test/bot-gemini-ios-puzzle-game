import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class DailyPlayGoalIntegrationTests: XCTestCase {
    func testViewModelRecordsScoreAndMergeDeltasOnMove() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 0)
        try? gameStore.save(GameSession(board: board, bestScore: 0))

        let goalStore = InMemoryDailyPlayGoalStore()
        let goalController = DailyPlayGoalController(store: goalStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 77))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyPlayGoalController: goalController
        )

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.scoreEarned, 8)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.mergesMade, 1)
        XCTAssertEqual(try? goalStore.load(), viewModel.dailyPlayGoalSnapshot)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowDailyPlayGoal)
        XCTAssertFalse(rootView.shouldShowDailyPlayGoalStoreError)

        viewModel.resetDailyPlayGoal()
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.scoreEarned, 0)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.mergesMade, 0)
    }

    func testFileBackedAssemblyPersistsGoalAndRecoversFromCorruptedStore() {
        let suiteName = "DailyPlayGoalIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-daily-goal-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let goalKey = "test.daily_play_goal.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 88),
            userDefaults: defaults,
            dailyPlayGoalKey: goalKey
        )
        _ = firstAssembly.dailyPlayGoalController.recordProgress(gamesDelta: 1, scoreDelta: 500, mergesDelta: 10)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 89),
            userDefaults: defaults,
            dailyPlayGoalKey: goalKey
        )
        XCTAssertEqual(secondAssembly.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 1)
        XCTAssertEqual(secondAssembly.dailyPlayGoalSnapshot?.currentDay.scoreEarned, 500)
        XCTAssertEqual(secondAssembly.dailyPlayGoalSnapshot?.currentDay.mergesMade, 10)
        XCTAssertNil(secondAssembly.lastDailyPlayGoalStoreError)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 0)

        defaults.set(Data("{broken".utf8), forKey: goalKey)
        let corruptedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 90),
            userDefaults: defaults,
            dailyPlayGoalKey: goalKey
        )
        XCTAssertEqual(corruptedAssembly.lastDailyPlayGoalStoreError, .corruptedData)

        let rootView = corruptedAssembly.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowDailyPlayGoalStoreError)

        var didReset = false
        let banner = DailyPlayGoalStoreErrorBannerView(error: .corruptedData) {
            didReset = true
        }
        XCTAssertEqual(banner.resetButtonTitle, "Reset")
        XCTAssertTrue(banner.accessibilityLabel.contains("could not be read"))
        banner.onReset?()
        XCTAssertTrue(didReset)

        rootView.onResetDailyPlayGoal?()
        XCTAssertNil(corruptedAssembly.lastDailyPlayGoalStoreError)
        XCTAssertEqual(corruptedAssembly.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 0)
    }

    func testNonMoveActionsDoNotCreditDailyGoalProgress() {
        let gameStore = InMemoryGameStateStore()
        let goalStore = InMemoryDailyPlayGoalStore()
        let goalController = DailyPlayGoalController(store: goalStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 95))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyPlayGoalController: goalController
        )

        viewModel.send(.startNewGame)
        viewModel.send(.selectBoardSize(.fiveByFive))
        viewModel.send(.undo)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 0)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.scoreEarned, 0)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.mergesMade, 0)
    }

    func testWinningThenUndoAndRewinCountsGameOnlyOnce() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 10_000)
        try? gameStore.save(GameSession(board: board, bestScore: 10_000))

        let goalStore = InMemoryDailyPlayGoalStore()
        let goalController = DailyPlayGoalController(store: goalStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 311))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyPlayGoalController: goalController
        )

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.rootState.isBoardWon)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 1)

        viewModel.send(.undo)
        XCTAssertTrue(viewModel.rootState.isBoardPlaying)

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.rootState.isBoardWon)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 1)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.dailyPlayGoalSnapshot?.currentDay.gamesPlayed, 1)
    }
}
#endif
