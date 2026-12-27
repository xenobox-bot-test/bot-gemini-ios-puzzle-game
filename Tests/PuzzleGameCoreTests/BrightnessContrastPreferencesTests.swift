import XCTest
@testable import PuzzleGameCore

final class BrightnessContrastPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsPresetsClampingAndNoOpSaveGuard() {
        let store = InMemoryBrightnessContrastPreferencesStore()
        let controller = BrightnessContrastPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.preset, .standard)
        XCTAssertEqual(controller.snapshot.brightness, 0.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.contrast, 1.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.blueLightFilterStrength, 0.0, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.followSystemHighContrast)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPreset(.standard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPreset(.lowLight))
        XCTAssertEqual(controller.snapshot.preset, .lowLight)
        XCTAssertEqual(controller.snapshot.brightness, -0.15, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.blueLightFilterStrength, 0.35, accuracy: 0.001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setBrightness(2.0))
        XCTAssertEqual(controller.snapshot.preset, .custom)
        XCTAssertEqual(controller.snapshot.brightness, BrightnessContrastBounds.maxBrightness, accuracy: 0.001)
        XCTAssertTrue(controller.setContrast(.nan))
        XCTAssertEqual(controller.snapshot.contrast, 1.0, accuracy: 0.001)
        XCTAssertTrue(controller.setBlueLightFilterStrength(1.0))
        XCTAssertEqual(controller.snapshot.blueLightFilterStrength, BrightnessContrastBounds.maxBlueLightFilter, accuracy: 0.001)
    }

    func testEffectiveContrastAndAdjustedLuminance() {
        let standard = BrightnessContrastPreferencesSnapshot.default
        XCTAssertEqual(standard.effectiveContrast(systemIncreaseContrast: false), 1.0, accuracy: 0.001)
        XCTAssertEqual(standard.effectiveContrast(systemIncreaseContrast: true), 1.25, accuracy: 0.001)
        XCTAssertEqual(standard.adjustedLuminance(for: 0.7, systemIncreaseContrast: false), 0.7, accuracy: 0.001)
        XCTAssertEqual(standard.adjustedLuminance(for: 0.7, systemIncreaseContrast: true), 0.75, accuracy: 0.001)
        XCTAssertEqual(standard.adjustedLuminance(for: .nan), 0.5, accuracy: 0.001)

        let manual = BrightnessContrastPreferencesSnapshot(
            preset: .custom,
            brightness: 0.2,
            contrast: 1.4,
            blueLightFilterStrength: 0.1,
            followSystemHighContrast: false
        )
        XCTAssertEqual(manual.effectiveContrast(systemIncreaseContrast: true), 1.4, accuracy: 0.001)
        XCTAssertEqual(manual.adjustedLuminance(for: 0.9, systemIncreaseContrast: true), 1.0, accuracy: 0.001)
        XCTAssertEqual(manual.adjustedLuminance(for: 0.0, systemIncreaseContrast: true), 0.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedContrastDecoding() throws {
        let suiteName = "BrightnessContrastPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "brightnessContrast.test"
        let store = UserDefaultsBrightnessContrastPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = BrightnessContrastPreferencesSnapshot(
            preset: .highContrast,
            brightness: 0.0,
            contrast: 1.35,
            blueLightFilterStrength: 0.1,
            followSystemHighContrast: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"preset":"standard","brightness":0.0,"contrast":2.5,"blueLightFilterStrength":0.0,"followSystemHighContrast":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case BrightnessContrastPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryBrightnessContrastPreferencesStore()
        store.forcedLoadError = .corruptedData("bad json")
        let controller = BrightnessContrastPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("bad json"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write error")
        XCTAssertFalse(controller.setFollowSystemHighContrast(false))
        XCTAssertTrue(controller.snapshot.followSystemHighContrast)
        XCTAssertEqual(controller.error, .saveFailed("write error"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
