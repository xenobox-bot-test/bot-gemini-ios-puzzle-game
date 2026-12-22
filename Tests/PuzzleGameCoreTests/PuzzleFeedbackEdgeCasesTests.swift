import XCTest
@testable import PuzzleGameCore

final class PuzzleFeedbackEdgeCasesTests: XCTestCase {
    func testAllFeedbackDisabledSuppressesCallbacksAndZeroesDuration() {
        var callbackCount = 0
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { _ in callbackCount += 1 },
            onHaptic: { _ in callbackCount += 1 }
        )
        let settings = PuzzleSettings(
            soundEnabled: false,
            hapticsEnabled: false,
            reducedMotion: true,
            theme: .highContrast
        )
        let events: [PuzzleFeedbackEvent] = [
            .move,
            .merge(highestValue: 512),
            .undo,
            .gameOver,
            .invalidMove,
            .newGame
        ]

        for event in events {
            let plan = dispatcher.dispatch(event, settings: settings)
            XCTAssertNil(plan.sound)
            XCTAssertNil(plan.haptic)
            XCTAssertEqual(plan.animationDuration, 0.0)
            XCTAssertTrue(plan.isMotionReduced)
        }
        XCTAssertEqual(callbackCount, 0)
    }

    func testMergeHapticThresholdBoundaryAt512() {
        for value in [0, 2, 256, 511] {
            let plan = PuzzleFeedbackDispatcher.plan(
                for: .merge(highestValue: value),
                settings: .defaultSettings
            )
            XCTAssertEqual(plan.haptic, .medium)
            XCTAssertEqual(plan.sound, .merge)
        }
        for value in [512, 2048, 65_536] {
            let plan = PuzzleFeedbackDispatcher.plan(
                for: .merge(highestValue: value),
                settings: .defaultSettings
            )
            XCTAssertEqual(plan.haptic, .heavy)
            XCTAssertEqual(plan.sound, .merge)
        }
    }

    func testDispatcherWithNilCallbacksMatchesStaticPlan() {
        let dispatcher = PuzzleFeedbackDispatcher()
        let events: [PuzzleFeedbackEvent] = [
            .move,
            .merge(highestValue: 1024),
            .undo,
            .gameOver,
            .invalidMove,
            .newGame
        ]
        for event in events {
            XCTAssertEqual(
                dispatcher.dispatch(event, settings: .defaultSettings),
                PuzzleFeedbackDispatcher.plan(for: event, settings: .defaultSettings)
            )
        }
    }

    func testThemeSelectionDoesNotAlterFeedbackPlan() {
        let plans = PuzzleTheme.allCases.map { theme in
            let settings = PuzzleSettings(theme: theme)
            return PuzzleFeedbackDispatcher.plan(for: .merge(highestValue: 512), settings: settings)
        }
        XCTAssertEqual(Set(plans.map { $0.sound }), [.merge])
        XCTAssertEqual(Set(plans.map { $0.haptic }), [.heavy])
        XCTAssertEqual(Set(plans.map { $0.animationDuration }), [PuzzleFeedbackDispatcher.defaultMergeDuration])
        XCTAssertEqual(Set(plans.map { $0.isMotionReduced }), [false])
    }

    func testFeedbackReflectsLiveSettingsControllerToggles() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let dispatcher = PuzzleFeedbackDispatcher(
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        _ = controller.dispatch(.toggleSound)
        let afterSoundOff = dispatcher.dispatch(.move, settings: controller.settings)
        XCTAssertNil(afterSoundOff.sound)
        XCTAssertEqual(afterSoundOff.haptic, .light)

        _ = controller.dispatch(.toggleHaptics)
        let afterHapticsOff = dispatcher.dispatch(.move, settings: controller.settings)
        XCTAssertNil(afterHapticsOff.sound)
        XCTAssertNil(afterHapticsOff.haptic)

        _ = controller.dispatch(.toggleReducedMotion)
        let afterReduced = dispatcher.dispatch(.move, settings: controller.settings)
        XCTAssertEqual(afterReduced.animationDuration, 0.0)
        XCTAssertTrue(afterReduced.isMotionReduced)

        XCTAssertTrue(sounds.isEmpty)
        XCTAssertEqual(haptics, [.light])
    }
}
