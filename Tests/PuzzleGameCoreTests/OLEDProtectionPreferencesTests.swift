import XCTest
@testable import PuzzleGameCore

final class OLEDProtectionPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryOLEDProtectionPreferencesStore()
        let controller = OLEDProtectionPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.pixelShiftMaxPoints, 2)
        XCTAssertEqual(controller.snapshot.pixelShiftIntervalSeconds, 90)
        XCTAssertTrue(controller.snapshot.idleDimEnabled)
        XCTAssertEqual(controller.snapshot.idleDimDelaySeconds, 120)
        XCTAssertEqual(controller.snapshot.dimBrightnessMultiplier, 0.45, accuracy: 0.001)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPixelShiftMaxPoints(99))
        XCTAssertEqual(controller.snapshot.pixelShiftMaxPoints, OLEDProtectionBounds.maxShiftPoints)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setPixelShiftIntervalSeconds(5))
        XCTAssertEqual(controller.snapshot.pixelShiftIntervalSeconds, OLEDProtectionBounds.minShiftIntervalSeconds)
        XCTAssertTrue(controller.setIdleDimDelaySeconds(999))
        XCTAssertEqual(controller.snapshot.idleDimDelaySeconds, OLEDProtectionBounds.maxIdleDimDelaySeconds)
        XCTAssertTrue(controller.setDimBrightnessMultiplier(.infinity))
        XCTAssertEqual(controller.snapshot.dimBrightnessMultiplier, 0.45, accuracy: 0.001)
    }

    func testPixelShiftRotationAndIdleDimmingRules() {
        let profile = OLEDProtectionPreferencesSnapshot(
            enabled: true,
            pixelShiftMaxPoints: 3,
            pixelShiftIntervalSeconds: 60,
            idleDimEnabled: true,
            idleDimDelaySeconds: 120,
            dimBrightnessMultiplier: 0.4
        )
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: -5), .zero)
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: .nan), .zero)
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: 0), .zero)
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: 60), OLEDProtectionOffset(dx: 3, dy: 0))
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: 120), OLEDProtectionOffset(dx: 0, dy: 3))
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: 180), OLEDProtectionOffset(dx: -3, dy: 0))
        XCTAssertEqual(profile.pixelShiftOffset(elapsedSeconds: 240), .zero)

        XCTAssertEqual(profile.effectiveBrightnessMultiplier(idleSeconds: 119.9), 1.0, accuracy: 0.001)
        XCTAssertEqual(profile.effectiveBrightnessMultiplier(idleSeconds: 120.0), 0.4, accuracy: 0.001)
        XCTAssertEqual(profile.effectiveBrightnessMultiplier(idleSeconds: .nan), 1.0, accuracy: 0.001)

        let disabled = OLEDProtectionPreferencesSnapshot(enabled: false, pixelShiftMaxPoints: 3, pixelShiftIntervalSeconds: 60, idleDimEnabled: true, idleDimDelaySeconds: 60, dimBrightnessMultiplier: 0.3)
        XCTAssertEqual(disabled.pixelShiftOffset(elapsedSeconds: 60), .zero)
        XCTAssertEqual(disabled.effectiveBrightnessMultiplier(idleSeconds: 600), 1.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedBoundsDecoding() throws {
        let suiteName = "OLEDProtectionPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "oledProtection.test"
        let store = UserDefaultsOLEDProtectionPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = OLEDProtectionPreferencesSnapshot(
            enabled: true,
            pixelShiftMaxPoints: 4,
            pixelShiftIntervalSeconds: 120,
            idleDimEnabled: false,
            idleDimDelaySeconds: 180,
            dimBrightnessMultiplier: 0.55
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"pixelShiftMaxPoints":12,"pixelShiftIntervalSeconds":90,"idleDimEnabled":true,"idleDimDelaySeconds":120,"dimBrightnessMultiplier":0.5}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case OLEDProtectionPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryOLEDProtectionPreferencesStore()
        store.forcedLoadError = .corruptedData("invalid")
        let controller = OLEDProtectionPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("invalid"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("no space")
        XCTAssertFalse(controller.setIdleDimEnabled(false))
        XCTAssertTrue(controller.snapshot.idleDimEnabled)
        XCTAssertEqual(controller.error, .saveFailed("no space"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
