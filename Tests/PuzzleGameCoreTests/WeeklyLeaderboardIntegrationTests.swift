import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class WeeklyLeaderboardIntegrationTests: XCTestCase {
    func testViewModelRecordsFinishedGameOnceAndResets() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 0)
        try? gameStore.save(GameSession(board: board, bestScore: 0))

        let leaderboardStore = InMemoryWeeklyLeaderboardStore()
        let leaderboardController = WeeklyLeaderboardController(store: leaderboardStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 41))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            weeklyLeaderboardController: leaderboardController
        )

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.weeklyLeaderboardSnapshot?.entries.count, 1)
        XCTAssertEqual(viewModel.weeklyLeaderboardSnapshot?.entries.first?.highestTile, 2048)

        viewModel.send(.undo)
        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.weeklyLeaderboardSnapshot?.entries.count, 1)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowWeeklyLeaderboard)
        XCTAssertFalse(rootView.shouldShowWeeklyLeaderboardError)

        viewModel.resetWeeklyLeaderboard()
        XCTAssertEqual(viewModel.weeklyLeaderboardSnapshot?.entries.count, 0)
    }

    func testFileBackedAssemblyPersistsLeaderboardAndRecoversFromCorruptedStore() {
        let suiteName = "WeeklyLeaderboardIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-weekly-leaderboard-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let leaderboardKey = "test.weekly_leaderboard.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 42),
            userDefaults: defaults,
            weeklyLeaderboardKey: leaderboardKey
        )
        _ = firstAssembly.weeklyLeaderboardController.recordGame(
            score: 4096,
            highestTile: 512,
            boardSize: .fourByFour
        )

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 42),
            userDefaults: defaults,
            weeklyLeaderboardKey: leaderboardKey
        )
        XCTAssertEqual(secondAssembly.weeklyLeaderboardSnapshot?.personalBestScore, 4096)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.weeklyLeaderboardSnapshot?.entries.count, 0)

        defaults.set(Data("corrupted".utf8), forKey: leaderboardKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 42),
            userDefaults: defaults,
            weeklyLeaderboardKey: leaderboardKey
        )
        XCTAssertEqual(brokenAssembly.lastWeeklyLeaderboardStoreError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowWeeklyLeaderboardError)

        brokenAssembly.resetWeeklyLeaderboard()
        XCTAssertNil(brokenAssembly.lastWeeklyLeaderboardStoreError)
        XCTAssertEqual(brokenAssembly.weeklyLeaderboardSnapshot?.entries.count, 0)
    }

    func testViewModelSkipsRecordingZeroScoreFinishedGame() {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 8],
            [0, 4, 2, 16]
        ], score: 0)
        try? gameStore.save(GameSession(board: board, bestScore: 0))

        let leaderboardStore = InMemoryWeeklyLeaderboardStore()
        let leaderboardController = WeeklyLeaderboardController(store: leaderboardStore)
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 7))
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            weeklyLeaderboardController: leaderboardController
        )

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.rootState.isBoardFinished)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertEqual(viewModel.weeklyLeaderboardSnapshot?.entries.count, 0)
    }
}
#endif
