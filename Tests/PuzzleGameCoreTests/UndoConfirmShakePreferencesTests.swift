import XCTest
@testable import PuzzleGameCore

final class UndoConfirmShakePreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteThreshold() {
        let clamped = UndoConfirmShakePreferencesSnapshot(
            isEnabled: true,
            sensitivity: .firm,
            thresholdMilliG: 900,
            cooldownMs: 50,
            showConfirmationBanner: false
        )
        XCTAssertEqual(clamped.thresholdMilliG, UndoConfirmShakeBounds.maxThresholdMilliG)
        XCTAssertEqual(clamped.cooldownMs, UndoConfirmShakeBounds.minCooldownMs)
        XCTAssertEqual(clamped.effectiveThresholdG(), 4.2, accuracy: 0.0001)
        XCTAssertFalse(clamped.triggersUndo(peakAccelerationG: .nan))
        XCTAssertFalse(clamped.triggersUndo(peakAccelerationG: .infinity))
        XCTAssertFalse(clamped.triggersUndo(peakAccelerationG: 3.5))
        XCTAssertTrue(clamped.triggersUndo(peakAccelerationG: 4.3))

        let disabled = UndoConfirmShakePreferencesSnapshot(isEnabled: false, thresholdMilliG: 150)
        XCTAssertFalse(disabled.triggersUndo(peakAccelerationG: 10.0))
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = UndoConfirmShakePreferencesSnapshot(
            isEnabled: true,
            sensitivity: .gentle,
            thresholdMilliG: 200,
            cooldownMs: 900,
            showConfirmationBanner: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(UndoConfirmShakePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidThreshold = """
        {"isEnabled":true,"sensitivity":"standard","thresholdMilliG":100,"cooldownMs":750,"showConfirmationBanner":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(UndoConfirmShakePreferencesSnapshot.self, from: invalidThreshold))

        let invalidCooldown = """
        {"isEnabled":true,"sensitivity":"standard","thresholdMilliG":220,"cooldownMs":5000,"showConfirmationBanner":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(UndoConfirmShakePreferencesSnapshot.self, from: invalidCooldown))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "UndoConfirmShakePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsUndoConfirmShakePreferencesStore(userDefaults: defaults, storageKey: "test.shake")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = UndoConfirmShakePreferencesSnapshot(
            isEnabled: true,
            sensitivity: .firm,
            thresholdMilliG: 260,
            cooldownMs: 1100,
            showConfirmationBanner: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.shake")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryUndoConfirmShakePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = UndoConfirmShakePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setSensitivity(.standard))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setSensitivity(.gentle))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.sensitivity, .standard)

        XCTAssertTrue(controller.setThresholdMilliG(280))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.thresholdMilliG, 280)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
