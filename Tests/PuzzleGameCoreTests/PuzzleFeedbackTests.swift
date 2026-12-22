import XCTest
@testable import PuzzleGameCore

final class PuzzleFeedbackTests: XCTestCase {
    func testDefaultSettingsEmitSoundHapticAndNonZeroDuration() {
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        let movePlan = dispatcher.dispatch(.move, settings: .defaultSettings)
        XCTAssertEqual(movePlan.sound, .slide)
        XCTAssertEqual(movePlan.haptic, .light)
        XCTAssertEqual(movePlan.animationDuration, PuzzleFeedbackDispatcher.defaultMoveDuration)
        XCTAssertFalse(movePlan.isMotionReduced)

        let highMergePlan = dispatcher.dispatch(.merge(highestValue: 512), settings: .defaultSettings)
        XCTAssertEqual(highMergePlan.sound, .merge)
        XCTAssertEqual(highMergePlan.haptic, .heavy)
        XCTAssertEqual(highMergePlan.animationDuration, PuzzleFeedbackDispatcher.defaultMergeDuration)

        let lowMergePlan = dispatcher.dispatch(.merge(highestValue: 64), settings: .defaultSettings)
        XCTAssertEqual(lowMergePlan.haptic, .medium)

        XCTAssertEqual(sounds, [.slide, .merge, .merge])
        XCTAssertEqual(haptics, [.light, .heavy, .medium])
    }

    func testDisabledSoundAndHapticsSuppressCallbacksIndependently() {
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        let soundOff = PuzzleSettings(soundEnabled: false, hapticsEnabled: true, reducedMotion: false)
        _ = dispatcher.dispatch(.undo, settings: soundOff)
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertEqual(haptics, [.light])

        let hapticsOff = PuzzleSettings(soundEnabled: true, hapticsEnabled: false, reducedMotion: false)
        _ = dispatcher.dispatch(.gameOver, settings: hapticsOff)
        XCTAssertEqual(sounds, [.gameOver])
        XCTAssertEqual(haptics, [.light])
    }

    func testReducedMotionZeroesDurationAcrossAllEvents() {
        let reduced = PuzzleSettings(soundEnabled: true, hapticsEnabled: true, reducedMotion: true)
        let events: [PuzzleFeedbackEvent] = [
            .move,
            .merge(highestValue: 16),
            .undo,
            .gameOver,
            .invalidMove,
            .newGame
        ]
        for event in events {
            let plan = PuzzleFeedbackDispatcher.plan(for: event, settings: reduced)
            XCTAssertEqual(plan.animationDuration, 0.0)
            XCTAssertTrue(plan.isMotionReduced)
        }
    }

    func testInvalidMoveAndNewGameProduceExpectedFeedbackStyles() {
        let invalidPlan = PuzzleFeedbackDispatcher.plan(for: .invalidMove, settings: .defaultSettings)
        XCTAssertEqual(invalidPlan.sound, .bump)
        XCTAssertEqual(invalidPlan.haptic, .warning)
        XCTAssertEqual(invalidPlan.animationDuration, 0.08)

        let newGamePlan = PuzzleFeedbackDispatcher.plan(for: .newGame, settings: .defaultSettings)
        XCTAssertEqual(newGamePlan.sound, .slide)
        XCTAssertEqual(newGamePlan.haptic, .light)
        XCTAssertEqual(newGamePlan.animationDuration, PuzzleFeedbackDispatcher.defaultResetDuration)
    }
}
