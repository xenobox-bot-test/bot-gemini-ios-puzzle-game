import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameViewModelDailyBadgeTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelPublishesDailyBadgeSummaryOnDailyStartAndRefresh() {
        let statsStore = InMemoryDailyChallengeStatsStore()
        let statsController = DailyChallengeStatsController(store: statsStore)
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2001),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        var summaries: [DailyChallengeBadgeSummary?] = []
        let cancellable = viewModel.$dailyBadgeSummary.sink { summary in
            summaries.append(summary)
        }
        defer { cancellable.cancel() }

        XCTAssertNil(viewModel.dailyBadgeSummary)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: date)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, false)

        statsController.recordCompletion(for: seed, score: 1500, highestTile: 256)
        viewModel.refreshDailyBadgeSummary()
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.highestDailyScore, 1500)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, true)

        viewModel.send(.startNewGame)
        XCTAssertNil(viewModel.dailyBadgeSummary)
        XCTAssertTrue(summaries.contains(where: { $0?.isCompletedToday == true }))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenResolvesLiveViewModelBadgeSummaryAndExplicitOverride() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2002),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)
        XCTAssertNil(screen.resolvedDailyBadgeSummary)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.badgeText, "No streak")

        let override = DailyChallengeBadgeSummary(
            activeStreak: 6,
            longestStreak: 10,
            totalCompletedDays: 15,
            highestDailyScore: 4096,
            isCompletedToday: true
        )
        let overrideScreen = PuzzleGameScreen(viewModel: viewModel, dailyBadgeSummary: override)
        XCTAssertEqual(overrideScreen.resolvedDailyBadgeSummary, override)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelWithoutDailyStatsControllerKeepsSummaryNil() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2003)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertNil(viewModel.dailyBadgeSummary)
    }
    #endif
}
