import XCTest
@testable import PuzzleGameCore

final class QuickRestartGesturePreferencesTests: XCTestCase {
    func testSnapshotClampingPromptAndFiniteProgress() {
        let clamped = QuickRestartGesturePreferencesSnapshot(
            isEnabled: true,
            gesture: .twoFingerLongPress,
            holdDelayMs: 5000,
            minMovesBeforePrompt: 0,
            playHapticOnTrigger: false
        )
        XCTAssertEqual(clamped.holdDelayMs, QuickRestartGestureBounds.maxHoldDelayMs)
        XCTAssertEqual(clamped.minMovesBeforePrompt, QuickRestartGestureBounds.minMinMovesBeforePrompt)
        XCTAssertTrue(clamped.requiresPrompt(currentMoveCount: 1))
        XCTAssertFalse(clamped.requiresPrompt(currentMoveCount: 0))
        XCTAssertEqual(clamped.holdProgress(elapsedMs: .nan), 0)
        XCTAssertEqual(clamped.holdProgress(elapsedMs: .infinity), 0)
        XCTAssertEqual(clamped.holdProgress(elapsedMs: 750), 0.5, accuracy: 0.0001)
        XCTAssertEqual(clamped.holdProgress(elapsedMs: 3000), 1.0, accuracy: 0.0001)

        let disabled = QuickRestartGesturePreferencesSnapshot(isEnabled: false, minMovesBeforePrompt: 1)
        XCTAssertFalse(disabled.requiresPrompt(currentMoveCount: 100))
        XCTAssertEqual(disabled.holdProgress(elapsedMs: 500), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = QuickRestartGesturePreferencesSnapshot(
            isEnabled: true,
            gesture: .tripleTap,
            holdDelayMs: 800,
            minMovesBeforePrompt: 12,
            playHapticOnTrigger: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(QuickRestartGesturePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidDelay = """
        {"isEnabled":true,"gesture":"twoFingerLongPress","holdDelayMs":100,"minMovesBeforePrompt":5,"playHapticOnTrigger":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(QuickRestartGesturePreferencesSnapshot.self, from: invalidDelay))

        let invalidMoves = """
        {"isEnabled":true,"gesture":"twoFingerLongPress","holdDelayMs":600,"minMovesBeforePrompt":90,"playHapticOnTrigger":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(QuickRestartGesturePreferencesSnapshot.self, from: invalidMoves))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "QuickRestartGesturePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsQuickRestartGesturePreferencesStore(userDefaults: defaults, storageKey: "test.quickRestart")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = QuickRestartGesturePreferencesSnapshot(
            isEnabled: true,
            gesture: .edgeSwipeDown,
            holdDelayMs: 900,
            minMovesBeforePrompt: 15,
            playHapticOnTrigger: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.quickRestart")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryQuickRestartGesturePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = QuickRestartGesturePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setGesture(.twoFingerLongPress))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setGesture(.tripleTap))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.gesture, .twoFingerLongPress)

        XCTAssertTrue(controller.setHoldDelayMs(1000))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.holdDelayMs, 1000)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
