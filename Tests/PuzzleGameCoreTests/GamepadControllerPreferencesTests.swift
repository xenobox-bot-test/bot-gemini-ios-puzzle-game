import XCTest
@testable import PuzzleGameCore

final class GamepadControllerPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryGamepadControllerPreferencesStore()
        let controller = GamepadControllerPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.buttonLayout, .standard)
        XCTAssertEqual(controller.snapshot.analogDeadzonePercent, 15)
        XCTAssertEqual(controller.snapshot.directionalRepeatDelayMs, 250)
        XCTAssertTrue(controller.snapshot.rumbleEnabled)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setButtonLayout(.standard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setButtonLayout(.swappedConfirmCancel))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setButtonLayout(.swappedConfirmCancel))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testStickMagnitudeAcceptanceAcrossLayoutsAndNonFiniteInputs() {
        let standard = GamepadControllerPreferencesSnapshot(
            enabled: true,
            buttonLayout: .standard,
            analogDeadzonePercent: 20
        )
        XCTAssertFalse(standard.shouldAcceptStickMagnitude(-0.5))
        XCTAssertFalse(standard.shouldAcceptStickMagnitude(.nan))
        XCTAssertFalse(standard.shouldAcceptStickMagnitude(.infinity))
        XCTAssertFalse(standard.shouldAcceptStickMagnitude(0.19))
        XCTAssertTrue(standard.shouldAcceptStickMagnitude(0.20))
        XCTAssertTrue(standard.shouldAcceptStickMagnitude(0.85))

        let dpadOnly = GamepadControllerPreferencesSnapshot(
            enabled: true,
            buttonLayout: .dpadOnly,
            analogDeadzonePercent: 10
        )
        XCTAssertFalse(dpadOnly.shouldAcceptStickMagnitude(1.0))

        let disabled = GamepadControllerPreferencesSnapshot(enabled: false, analogDeadzonePercent: 5)
        XCTAssertFalse(disabled.shouldAcceptStickMagnitude(1.0))
    }

    @MainActor
    func testBoundsValidationAndPersistenceFailure() {
        let store = InMemoryGamepadControllerPreferencesStore()
        let controller = GamepadControllerPreferencesController(store: store)

        XCTAssertFalse(controller.setAnalogDeadzonePercent(12))
        XCTAssertEqual(controller.error, .invalidDeadzonePercent(12))
        XCTAssertFalse(controller.setAnalogDeadzonePercent(50))
        XCTAssertEqual(controller.error, .invalidDeadzonePercent(50))
        XCTAssertFalse(controller.setDirectionalRepeatDelayMs(125))
        XCTAssertEqual(controller.error, .invalidRepeatDelayMs(125))
        XCTAssertFalse(controller.setDirectionalRepeatDelayMs(700))
        XCTAssertEqual(controller.error, .invalidRepeatDelayMs(700))

        XCTAssertTrue(controller.setAnalogDeadzonePercent(25))
        XCTAssertTrue(controller.setDirectionalRepeatDelayMs(300))
        XCTAssertNil(controller.error)

        store.saveError = .persistenceFailure("disk full")
        XCTAssertFalse(controller.setRumbleEnabled(false))
        XCTAssertTrue(controller.snapshot.rumbleEnabled)
        XCTAssertEqual(controller.error, .persistenceFailure("disk full"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndInvalidDecodeRejection() {
        let suiteName = "GamepadControllerPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.gamepad_controller_preferences"
        let store = UserDefaultsGamepadControllerPreferencesStore(userDefaults: defaults, key: key)
        let controller = GamepadControllerPreferencesController(store: store)

        XCTAssertTrue(controller.setButtonLayout(.dpadOnly))
        XCTAssertTrue(controller.setAnalogDeadzonePercent(30))
        XCTAssertTrue(controller.setDirectionalRepeatDelayMs(400))
        XCTAssertTrue(controller.setRumbleEnabled(false))

        let reloaded = GamepadControllerPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.buttonLayout, .dpadOnly)
        XCTAssertEqual(reloaded.snapshot.analogDeadzonePercent, 30)
        XCTAssertEqual(reloaded.snapshot.directionalRepeatDelayMs, 400)
        XCTAssertFalse(reloaded.snapshot.rumbleEnabled)

        let invalidPayload = #"{"enabled":true,"buttonLayout":"standard","analogDeadzonePercent":13,"directionalRepeatDelayMs":250,"rumbleEnabled":true}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = GamepadControllerPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setEnabled(false))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setButtonLayout(.swappedConfirmCancel))
        XCTAssertEqual(corrupted.snapshot.buttonLayout, .swappedConfirmCancel)
    }
}
