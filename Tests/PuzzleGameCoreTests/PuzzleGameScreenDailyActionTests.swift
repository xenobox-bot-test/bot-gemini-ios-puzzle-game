import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenDailyActionTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelStartAndRetryDailyChallengeActions() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2201),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertFalse(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Daily Challenge")

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let expectedSeed = DailyChallengeSeed(date: date)
        viewModel.startDailyChallenge(date: date, size: .fiveByFive)

        XCTAssertTrue(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.dailyChallengeButtonTitle, "Retry Daily")
        XCTAssertEqual(viewModel.activeDailyDateIdentifier, expectedSeed.dateIdentifier)
        XCTAssertEqual(viewModel.rootState.selectedSize, .fiveByFive)
        let initialBoard = viewModel.rootState.board

        viewModel.send(.swipe(SwipeVector(dx: -80, dy: 0)))
        viewModel.retryCurrentDailyChallenge(fallbackDate: Date(timeIntervalSince1970: 1_798_070_400))

        XCTAssertEqual(viewModel.activeDailyDateIdentifier, expectedSeed.dateIdentifier)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertEqual(viewModel.rootState.selectedSize, .fiveByFive)
        XCTAssertEqual(viewModel.rootState.board, initialBoard)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenTriggerDailyChallengeActionStartsThenRetriesSameDay() {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2202),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: referenceDate)

        screen.triggerDailyChallengeAction()
        let firstBoard = viewModel.rootState.board
        let expectedIdentifier = DailyChallengeSeed(date: referenceDate).dateIdentifier
        XCTAssertEqual(viewModel.activeDailyDateIdentifier, expectedIdentifier)

        viewModel.send(.swipe(SwipeVector(dx: 80, dy: 0)))
        screen.triggerDailyChallengeAction()
        XCTAssertEqual(viewModel.activeDailyDateIdentifier, expectedIdentifier)
        XCTAssertEqual(viewModel.rootState.board, firstBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRetryWithoutActiveDailyChallengeStartsFallbackDate() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2203)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let fallbackDate = Date(timeIntervalSince1970: 1_797_811_200)

        viewModel.retryCurrentDailyChallenge(fallbackDate: fallbackDate)
        XCTAssertTrue(viewModel.isDailyChallengeActive)
        XCTAssertEqual(viewModel.activeDailyDateIdentifier, DailyChallengeSeed(date: fallbackDate).dateIdentifier)
    }
    #endif
}
