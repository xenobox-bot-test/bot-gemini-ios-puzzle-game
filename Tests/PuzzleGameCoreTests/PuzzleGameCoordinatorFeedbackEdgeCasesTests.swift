import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorFeedbackEdgeCasesTests: XCTestCase {
    func testUndoWhenUnavailableEmitsNoFeedback() throws {
        let store = InMemoryGameStateStore()
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )
        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 1501),
            feedbackDispatcher: dispatcher
        )

        XCTAssertFalse(coordinator.undo())
        XCTAssertNil(coordinator.lastFeedbackPlan)
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertTrue(haptics.isEmpty)
    }

    func testBoardSizeChangeAndDailyChallengeEmitNewGameFeedback() throws {
        let store = InMemoryGameStateStore()
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )
        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 1502),
            feedbackDispatcher: dispatcher
        )

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .slide)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .light)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        coordinator.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .slide)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .light)

        XCTAssertEqual(sounds, [.slide, .slide])
        XCTAssertEqual(haptics, [.light, .light])
    }

    func testHighValueMergeEmitsHeavyHapticFeedback() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [256, 256, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )
        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 1503),
            feedbackDispatcher: dispatcher
        )

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.currentSession.board.highestTile(), 512)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .merge)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .heavy)
        XCTAssertEqual(sounds, [.merge])
        XCTAssertEqual(haptics, [.heavy])
    }

    func testCoordinatorReflectsDynamicPuzzleSettingsControllerUpdates() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board))

        let settingsController = PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            generator: SeededGenerator(seed: 1504),
            feedbackDispatcher: dispatcher,
            settingsProvider: { settingsController.settings }
        )

        _ = coordinator.submit(.right)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .slide)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .light)

        _ = settingsController.dispatch(.toggleSound)
        _ = settingsController.dispatch(.toggleHaptics)
        _ = settingsController.dispatch(.toggleReducedMotion)
        _ = coordinator.finishAnimationAndAdvance()
        _ = coordinator.submit(.left)
        XCTAssertNil(coordinator.lastFeedbackPlan?.sound)
        XCTAssertNil(coordinator.lastFeedbackPlan?.haptic)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.animationDuration, 0.0)
        XCTAssertEqual(sounds, [.slide])
        XCTAssertEqual(haptics, [.light])
    }
}
