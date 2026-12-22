import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameViewModelDailyBadgeEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRefreshDailyBadgeSummaryWithExplicitSeedAndResetToNil() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let day1 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_811_200))
        let day2 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        statsController.recordCompletion(for: day1, score: 1200, highestTile: 128)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2101),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertNil(viewModel.dailyBadgeSummary)

        viewModel.refreshDailyBadgeSummary(asOf: day2)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, false)

        viewModel.refreshDailyBadgeSummary()
        XCTAssertNil(viewModel.dailyBadgeSummary)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testInjectedDailyStatsControllerOverridesCoordinatorController() {
        let coordinatorStats = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let injectedStats = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: date)

        coordinatorStats.recordCompletion(for: seed, score: 500, highestTile: 64)
        injectedStats.recordCompletion(for: seed, score: 3200, highestTile: 512)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2102),
            dailyStatsController: coordinatorStats
        )
        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyStatsController: injectedStats
        )

        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(viewModel.dailyBadgeSummary?.highestDailyScore, 3200)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenOverrideRemainsAfterViewModelStartsNewGame() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2103),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let override = DailyChallengeBadgeSummary(
            activeStreak: 8,
            longestStreak: 12,
            totalCompletedDays: 20,
            highestDailyScore: 6400,
            isCompletedToday: true
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyBadgeSummary: override)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(screen.resolvedDailyBadgeSummary, override)

        viewModel.send(.startNewGame)
        XCTAssertNil(viewModel.dailyBadgeSummary)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary, override)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelComputesInitialSummaryFromActiveDailyCoordinator() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: date)
        statsController.recordCompletion(for: seed, score: 2048, highestTile: 256)

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2104),
            dailyStatsController: statsController
        )
        coordinator.startDailyChallenge(date: date, size: .fourByFour)

        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.highestDailyScore, 2048)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, true)
    }
    #endif
}
