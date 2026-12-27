import XCTest
@testable import PuzzleGameCore

final class ShakeToUndoPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryShakeToUndoPreferencesStore()
        let controller = ShakeToUndoPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.sensitivity, .medium)
        XCTAssertEqual(controller.snapshot.cooldownSeconds, 1.5, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.requireConfirmationPrompt)
        XCTAssertTrue(controller.snapshot.playHapticFeedback)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setCooldownSeconds(9.0))
        XCTAssertEqual(controller.snapshot.cooldownSeconds, ShakeToUndoBounds.maxCooldownSeconds, accuracy: 0.001)
        XCTAssertTrue(controller.setCooldownSeconds(.nan))
        XCTAssertEqual(controller.snapshot.cooldownSeconds, 1.5, accuracy: 0.001)
    }

    func testShouldTriggerUndoPolicy() {
        let disabled = ShakeToUndoPreferencesSnapshot.default
        XCTAssertFalse(disabled.shouldTriggerUndo(accelerationMagnitudeG: 4.0, elapsedSinceLastTrigger: 10.0, remainingUndos: 3))

        let active = ShakeToUndoPreferencesSnapshot(
            enabled: true,
            sensitivity: .medium,
            cooldownSeconds: 2.0,
            requireConfirmationPrompt: false,
            playHapticFeedback: true
        )
        XCTAssertFalse(active.shouldTriggerUndo(accelerationMagnitudeG: 2.1, elapsedSinceLastTrigger: 2.5, remainingUndos: 1))
        XCTAssertFalse(active.shouldTriggerUndo(accelerationMagnitudeG: 2.5, elapsedSinceLastTrigger: 1.9, remainingUndos: 1))
        XCTAssertFalse(active.shouldTriggerUndo(accelerationMagnitudeG: 2.5, elapsedSinceLastTrigger: 2.5, remainingUndos: 0))
        XCTAssertFalse(active.shouldTriggerUndo(accelerationMagnitudeG: .nan, elapsedSinceLastTrigger: 2.5, remainingUndos: 1))
        XCTAssertTrue(active.shouldTriggerUndo(accelerationMagnitudeG: 2.2, elapsedSinceLastTrigger: 2.0, remainingUndos: 2))
    }

    func testUserDefaultsRoundTripAndCorruptedCooldownDecoding() throws {
        let suiteName = "ShakeToUndoPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "shakeToUndo.test"
        let store = UserDefaultsShakeToUndoPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = ShakeToUndoPreferencesSnapshot(
            enabled: true,
            sensitivity: .firm,
            cooldownSeconds: 3.0,
            requireConfirmationPrompt: false,
            playHapticFeedback: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"sensitivity":"light","cooldownSeconds":0.1,"requireConfirmationPrompt":true,"playHapticFeedback":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case ShakeToUndoPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryShakeToUndoPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = ShakeToUndoPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setSensitivity(.light))
        XCTAssertEqual(controller.snapshot.sensitivity, .medium)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
