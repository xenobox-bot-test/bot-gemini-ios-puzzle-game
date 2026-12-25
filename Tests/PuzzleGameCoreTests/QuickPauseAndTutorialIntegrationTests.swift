import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class QuickPauseAndTutorialIntegrationTests: XCTestCase {
    func testViewModelHandlesPauseResumeAndTutorialFlow() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 901))
        let pauseController = QuickPauseResumeController(store: InMemoryQuickPauseResumeStore())
        let tutorialController = TutorialOnboardingController(store: InMemoryTutorialOnboardingStore())

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            quickPauseController: pauseController,
            tutorialOnboardingController: tutorialController
        )

        XCTAssertTrue(viewModel.pauseGame(reason: .userRequested, at: start))
        XCTAssertFalse(viewModel.pauseGame(reason: .appBackgrounded, at: start.addingTimeInterval(10)))
        XCTAssertEqual(viewModel.lastQuickPauseError, .alreadyPaused)

        XCTAssertTrue(viewModel.completeTutorialStep(.swipeBasics))
        XCTAssertFalse(viewModel.completeTutorialStep(.swipeBasics))
        XCTAssertEqual(viewModel.lastTutorialOnboardingError, .stepAlreadyCompleted(.swipeBasics))

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowQuickPauseCard)
        XCTAssertTrue(rootView.shouldShowQuickPauseError)
        XCTAssertTrue(rootView.shouldShowTutorialOnboardingCard)
        XCTAssertTrue(rootView.shouldShowTutorialOnboardingError)

        XCTAssertEqual(viewModel.resumeGame(at: start.addingTimeInterval(30)), 30)
        XCTAssertNil(viewModel.lastQuickPauseError)

        viewModel.skipTutorialOnboarding()
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.isCompleted, true)

        XCTAssertTrue(viewModel.pauseGame(reason: .userRequested, at: start.addingTimeInterval(40)))
        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.quickPauseSnapshot?.isPaused, false)
        XCTAssertNil(viewModel.lastQuickPauseError)

        viewModel.resetQuickPause()
        viewModel.restartTutorialOnboarding()
        XCTAssertEqual(viewModel.quickPauseSnapshot?.pauseCount, 0)
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.completedSteps, [])
        XCTAssertNil(viewModel.lastTutorialOnboardingError)
    }


    func testPausedMoveIsIgnoredAndActionsAutoCompleteTutorialSteps() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 903))
        let pauseController = QuickPauseResumeController(store: InMemoryQuickPauseResumeStore())
        let tutorialController = TutorialOnboardingController(store: InMemoryTutorialOnboardingStore())
        let loginStreakController = LoginStreakRewardController(store: InMemoryLoginStreakRewardStore())

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            loginStreakController: loginStreakController,
            quickPauseController: pauseController,
            tutorialOnboardingController: tutorialController
        )

        let boardBeforePause = viewModel.rootState.board
        XCTAssertTrue(viewModel.pauseGame(reason: .userRequested, at: start))
        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.rootState.board, boardBeforePause)
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.completedSteps, [])

        XCTAssertEqual(viewModel.resumeGame(at: start.addingTimeInterval(5)), 5)
        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
        }
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.completedSteps.contains(.swipeBasics), true)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.completedSteps.contains(.useUndoOnce), true)

        _ = viewModel.claimLoginStreakReward(on: start)
        XCTAssertEqual(viewModel.tutorialOnboardingSnapshot?.completedSteps.contains(.claimDailyReward), true)
        XCTAssertNil(viewModel.lastTutorialOnboardingError)
    }


    func testPausedUndoHintAndPowerUpAreBlockedWithoutConsumingResources() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 904))
        let pauseController = QuickPauseResumeController(store: InMemoryQuickPauseResumeStore())
        let hintController = HintQuotaController(store: InMemoryHintQuotaStore())
        let powerUpController = BoardPowerUpController(store: InMemoryBoardPowerUpStore())

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            hintQuotaController: hintController,
            powerUpController: powerUpController,
            quickPauseController: pauseController
        )

        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
        }
        let boardBeforePause = viewModel.rootState.board
        let hintsBeforePause = viewModel.hintQuotaSnapshot?.availableHints
        let undoCountBeforePause = viewModel.powerUpSnapshot?.quantity(for: .undoMove)

        XCTAssertTrue(viewModel.pauseGame(reason: .userRequested, at: start))
        viewModel.send(.undo)
        XCTAssertEqual(viewModel.rootState.board, boardBeforePause)

        XCTAssertFalse(viewModel.consumeHint(at: start))
        XCTAssertEqual(viewModel.hintQuotaSnapshot?.availableHints, hintsBeforePause)

        XCTAssertFalse(viewModel.usePowerUp(.undoMove))
        XCTAssertEqual(viewModel.powerUpSnapshot?.quantity(for: .undoMove), undoCountBeforePause)

        XCTAssertEqual(viewModel.resumeGame(at: start.addingTimeInterval(5)), 5)
        XCTAssertTrue(viewModel.consumeHint(at: start.addingTimeInterval(5)))
    }

    func testFileBackedAssemblyPersistsAndRecoversBothStores() {
        let suiteName = "QuickPauseAndTutorialIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-pause-tutorial-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let pauseKey = "test.quick_pause.v1"
        let tutorialKey = "test.tutorial_onboarding.v1"
        let start = Date(timeIntervalSince1970: 1_700_000_000)

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            quickPauseKey: pauseKey,
            tutorialOnboardingKey: tutorialKey
        )
        XCTAssertTrue(firstAssembly.pauseGame(reason: .dailyLimitPrompt, at: start))
        XCTAssertTrue(firstAssembly.completeTutorialStep(.mergeMatchingTiles))

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            quickPauseKey: pauseKey,
            tutorialOnboardingKey: tutorialKey
        )
        XCTAssertEqual(secondAssembly.quickPauseSnapshot?.isPaused, true)
        XCTAssertEqual(secondAssembly.tutorialOnboardingSnapshot?.completedSteps, [.mergeMatchingTiles])

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.quickPauseSnapshot?.isPaused, false)
        XCTAssertEqual(secondAssembly.tutorialOnboardingSnapshot?.completedSteps, [])

        defaults.set(Data("corrupted".utf8), forKey: pauseKey)
        defaults.set(Data("corrupted".utf8), forKey: tutorialKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 902),
            userDefaults: defaults,
            quickPauseKey: pauseKey,
            tutorialOnboardingKey: tutorialKey
        )
        XCTAssertEqual(brokenAssembly.lastQuickPauseError, .corruptedData)
        XCTAssertEqual(brokenAssembly.lastTutorialOnboardingError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowQuickPauseError)
        XCTAssertTrue(brokenRootView.shouldShowTutorialOnboardingError)

        brokenAssembly.resetQuickPause()
        brokenAssembly.restartTutorialOnboarding()
        XCTAssertNil(brokenAssembly.lastQuickPauseError)
        XCTAssertNil(brokenAssembly.lastTutorialOnboardingError)
    }
}
#endif
