import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorFeedbackTests: XCTestCase {
    func testCoordinatorEmitsMoveMergeInvalidUndoAndNewGameFeedback() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [4, 0, 0, 0],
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
            generator: SeededGenerator(seed: 1401),
            feedbackDispatcher: dispatcher
        )

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .merge)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .medium)

        _ = coordinator.finishAnimationAndAdvance()
        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .undo)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .light)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .slide)

        XCTAssertEqual(sounds, [.merge, .undo, .slide])
        XCTAssertEqual(haptics, [.medium, .light, .light])
    }

    func testCoordinatorEmitsInvalidMoveAndRespectsLiveSettingsProvider() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        var currentSettings = PuzzleSettings.defaultSettings
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 1402),
            feedbackDispatcher: dispatcher,
            settingsProvider: { currentSettings }
        )

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .bump)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .warning)

        currentSettings = PuzzleSettings(soundEnabled: false, hapticsEnabled: true, reducedMotion: true)
        _ = coordinator.submit(.right)
        XCTAssertNil(coordinator.lastFeedbackPlan?.sound)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .light)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.animationDuration, 0.0)
        XCTAssertEqual(sounds, [.bump])
        XCTAssertEqual(haptics, [.warning, .light])
    }

    func testCoordinatorEmitsGameOverWhenMoveLeavesNoAvailableMoves() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [512, 1024, 2, 4],
            [8, 16, 32, 0]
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
            generator: SeededGenerator(seed: 1403),
            feedbackDispatcher: dispatcher
        )

        let result = coordinator.submit(.right)
        if case .executed(let outcome, _) = result {
            XCTAssertTrue(outcome.moved)
        } else {
            XCTFail("Expected executed move outcome")
        }
        XCTAssertFalse(coordinator.currentSession.board.canMove())
        XCTAssertEqual(coordinator.lastFeedbackPlan?.sound, .gameOver)
        XCTAssertEqual(coordinator.lastFeedbackPlan?.haptic, .warning)
        XCTAssertEqual(sounds, [.gameOver])
        XCTAssertEqual(haptics, [.warning])
    }

    func testCoordinatorWithoutFeedbackDispatcherLeavesLastFeedbackPlanNil() throws {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1404))
        _ = coordinator.submit(.left)
        coordinator.startNewGame()
        XCTAssertNil(coordinator.lastFeedbackPlan)
    }
}
