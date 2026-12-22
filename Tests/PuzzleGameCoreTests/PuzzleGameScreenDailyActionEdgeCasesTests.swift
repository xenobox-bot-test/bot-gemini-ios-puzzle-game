import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenDailyActionEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testChangingBoardSizeExitsDailyChallengeAndClearsBadgeSummary() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2301),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_797_897_600)

        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertTrue(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Retry Daily")
        XCTAssertNotNil(viewModel.dailyBadgeSummary)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Daily Challenge")
        XCTAssertNil(viewModel.dailyBadgeSummary)
        XCTAssertEqual(viewModel.rootState.selectedSize, .fiveByFive)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testStartDailyChallengePreservesSelectedSizeWhenOmitted() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2302)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        viewModel.send(.selectBoardSize(.fiveByFive))

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        viewModel.startDailyChallenge(date: date)

        XCTAssertTrue(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.rootState.selectedSize, .fiveByFive)
        XCTAssertEqual(viewModel.rootState.board.size, 5)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRetryDailyChallengePreservesRecordedBadgeSummary() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2303),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: referenceDate)

        screen.triggerDailyChallengeAction()
        statsController.recordCompletion(for: seed, score: 2600, highestTile: 512)
        viewModel.refreshDailyBadgeSummary()
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.isCompletedToday, true)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.activeStreak, 1)

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.isCompletedToday, true)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.highestDailyScore, 2600)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testStartNewGameResetsDailyChallengeStateAndButtonTitle() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2304)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_797_897_600)

        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertTrue(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Retry Daily")

        viewModel.send(.startNewGame)
        XCTAssertFalse(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Daily Challenge")
        XCTAssertNil(viewModel.activeDailyDateIdentifier)
    }
    #endif
}
