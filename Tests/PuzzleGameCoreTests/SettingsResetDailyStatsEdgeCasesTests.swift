import Foundation
import XCTest
@testable import PuzzleGameCore

final class SettingsResetDailyStatsEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResetDailyStatsPreservesSettingsAndActiveGameState() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            generator: SeededGenerator(seed: 2501),
            dailyStatsController: statsController
        )
        let gameViewModel = PuzzleGameViewModel(coordinator: coordinator)
        let settingsController = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        let settingsViewModel = PuzzleSettingsViewModel(controller: settingsController)

        settingsViewModel.send(.toggleSound)
        settingsViewModel.send(.selectTheme(.highContrast))
        let expectedSettings = settingsViewModel.settings

        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        gameViewModel.startDailyChallenge(date: referenceDate, size: .fiveByFive)
        gameViewModel.send(.swipe(SwipeVector(dx: -80, dy: 0)))
        let boardBeforeReset = gameViewModel.rootState.board
        let scoreBeforeReset = gameViewModel.rootState.currentScore

        let screen = PuzzleGameScreen(
            viewModel: gameViewModel,
            settingsViewModel: settingsViewModel,
            dailyReferenceDate: referenceDate
        )
        screen.triggerResetDailyStats()

        XCTAssertEqual(settingsViewModel.settings, expectedSettings)
        XCTAssertEqual(gameViewModel.rootState.board, boardBeforeReset)
        XCTAssertEqual(gameViewModel.rootState.currentScore, scoreBeforeReset)
        XCTAssertEqual(gameViewModel.dailyBadgeSummary?.activeStreak, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRepeatedResetIsIdempotentAndClearsStoreOutsideDailyMode() throws {
        let statsStore = InMemoryDailyChallengeStatsStore()
        let statsController = DailyChallengeStatsController(store: statsStore)
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: date)
        statsController.recordCompletion(for: seed, score: 1500, highestTile: 256)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2502),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertNil(viewModel.dailyBadgeSummary)

        viewModel.resetDailyChallengeStats()
        viewModel.resetDailyChallengeStats()
        XCTAssertNil(statsController.lastSaveError)
        XCTAssertNil(try statsStore.load())
        XCTAssertNil(viewModel.dailyBadgeSummary)

        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.totalCompletedDays, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetDailyStatsDeletesFileBackedStatsStore() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-reset-daily-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("daily-stats.json")
        let statsController = DailyChallengeStatsController(
            store: FileDailyChallengeStatsStore(fileURL: fileURL)
        )
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        statsController.recordCompletion(for: DailyChallengeSeed(date: date), score: 2400, highestTile: 512)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2503),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)

        viewModel.resetDailyChallengeStats()
        XCTAssertNil(statsController.lastSaveError)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 0)
    }
    #endif
}
