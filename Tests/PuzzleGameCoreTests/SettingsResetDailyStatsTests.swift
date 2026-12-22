import Foundation
import XCTest
@testable import PuzzleGameCore

final class SettingsResetDailyStatsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testResetDailyChallengeStatsUpdatesPublishedBadgeSummaryAndStore() throws {
        let statsStore = InMemoryDailyChallengeStatsStore()
        let statsController = DailyChallengeStatsController(store: statsStore)
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2401),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        var emittedStreaks: [Int?] = []
        let cancellable = viewModel.$dailyBadgeSummary.sink { summary in
            emittedStreaks.append(summary?.activeStreak)
        }
        defer { cancellable.cancel() }

        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)
        viewModel.startDailyChallenge(date: referenceDate, size: .fourByFour)
        statsController.recordCompletion(for: seed, score: 3000, highestTile: 512)
        viewModel.refreshDailyBadgeSummary()
        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, true)

        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: referenceDate)
        screen.triggerResetDailyStats()

        XCTAssertEqual(viewModel.dailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.totalCompletedDays, 0)
        XCTAssertEqual(viewModel.dailyBadgeSummary?.isCompletedToday, false)
        XCTAssertNil(try statsStore.load())
        XCTAssertTrue(emittedStreaks.contains(1))
        XCTAssertEqual(emittedStreaks.last ?? nil, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSettingsViewCallbackInvokesResetHandler() {
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        var resetCount = 0
        let settingsView = PuzzleSettingsView(
            viewModel: settingsViewModel,
            onResetDailyStats: { resetCount += 1 }
        )
        settingsView.onResetDailyStats?()
        XCTAssertEqual(resetCount, 1)

        let defaultSettingsView = PuzzleSettingsView(viewModel: settingsViewModel)
        XCTAssertNil(defaultSettingsView.onResetDailyStats)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetWithoutDailyStatsControllerIsSafeNoOp() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2402)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        viewModel.resetDailyChallengeStats()
        XCTAssertNil(viewModel.dailyBadgeSummary)
    }
    #endif
}
