import XCTest
@testable import PuzzleGameCore

final class TouchHoldUndoPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTouchHoldUndoPreferencesStore()
        let controller = TouchHoldUndoPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .holdToRepeat)
        XCTAssertEqual(controller.snapshot.holdDelayMs, 450)
        XCTAssertEqual(controller.snapshot.repeatIntervalMs, 300)
        XCTAssertEqual(controller.snapshot.maxStepsPerHold, 5)
        XCTAssertTrue(controller.snapshot.playTickHaptic)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.holdToRepeat))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setHoldDelayMs(5000))
        XCTAssertEqual(controller.snapshot.holdDelayMs, TouchHoldUndoBounds.maxHoldDelayMs)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setHoldDelayMs(50))
        XCTAssertEqual(controller.snapshot.holdDelayMs, TouchHoldUndoBounds.minHoldDelayMs)

        XCTAssertTrue(controller.setRepeatIntervalMs(5000))
        XCTAssertEqual(controller.snapshot.repeatIntervalMs, TouchHoldUndoBounds.maxRepeatIntervalMs)

        XCTAssertTrue(controller.setMaxStepsPerHold(99))
        XCTAssertEqual(controller.snapshot.maxStepsPerHold, TouchHoldUndoBounds.maxMaxStepsPerHold)
    }

    func testStepsTriggeredCalculation() {
        let tapOnly = TouchHoldUndoPreferencesSnapshot(mode: .tapOnly, holdDelayMs: 400)
        XCTAssertEqual(tapOnly.stepsTriggered(forHoldDurationMs: 1000), 0)

        let single = TouchHoldUndoPreferencesSnapshot(mode: .holdSingleStep, holdDelayMs: 400)
        XCTAssertEqual(single.stepsTriggered(forHoldDurationMs: 399), 0)
        XCTAssertEqual(single.stepsTriggered(forHoldDurationMs: 400), 1)
        XCTAssertEqual(single.stepsTriggered(forHoldDurationMs: 2000), 1)

        let repeatMode = TouchHoldUndoPreferencesSnapshot(
            mode: .holdToRepeat,
            holdDelayMs: 400,
            repeatIntervalMs: 300,
            maxStepsPerHold: 4
        )
        XCTAssertEqual(repeatMode.stepsTriggered(forHoldDurationMs: 200), 0)
        XCTAssertEqual(repeatMode.stepsTriggered(forHoldDurationMs: 400), 1)
        XCTAssertEqual(repeatMode.stepsTriggered(forHoldDurationMs: 700), 2)
        XCTAssertEqual(repeatMode.stepsTriggered(forHoldDurationMs: 3000), 4)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.touchHoldUndoPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsTouchHoldUndoPreferencesStore(defaults: defaults)
        let snapshot = TouchHoldUndoPreferencesSnapshot(
            mode: .holdSingleStep,
            holdDelayMs: 600,
            repeatIntervalMs: 250,
            maxStepsPerHold: 3,
            playTickHaptic: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidHold = Data(#"{"holdDelayMs":50}"#.utf8)
        defaults.set(invalidHold, forKey: UserDefaultsTouchHoldUndoPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidSteps = Data(#"{"maxStepsPerHold":20}"#.utf8)
        defaults.set(invalidSteps, forKey: UserDefaultsTouchHoldUndoPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryTouchHoldUndoPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = TouchHoldUndoPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMode(.tapOnly))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.mode, .holdToRepeat)

        XCTAssertTrue(controller.setPlayTickHaptic(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.playTickHaptic)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
