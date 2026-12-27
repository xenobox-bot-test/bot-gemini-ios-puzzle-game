import XCTest
@testable import PuzzleGameCore

@MainActor
final class BatterySaverPreferencesTests: XCTestCase {
    func testModesEffectivePolicyAndPersistenceRoundTrip() throws {
        let suiteName = "BatterySaverPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBatterySaverPreferencesStore(userDefaults: defaults)
        let controller = BatterySaverPreferencesController(store: store)

        let activeLow = controller.effectivePolicy(batteryPercent: 18, isCharging: false, systemLowPowerMode: false)
        XCTAssertTrue(activeLow.isActive)
        XCTAssertEqual(activeLow.targetFrameRate, 30)
        XCTAssertTrue(activeLow.disableParticles)

        let charging = controller.effectivePolicy(batteryPercent: 10, isCharging: true, systemLowPowerMode: false)
        XCTAssertFalse(charging.isActive)
        XCTAssertEqual(charging.targetFrameRate, 60)

        let systemLowPower = controller.effectivePolicy(batteryPercent: 95, isCharging: true, systemLowPowerMode: true)
        XCTAssertTrue(systemLowPower.isActive)

        XCTAssertTrue(controller.setAutoThresholdPercent(30))
        XCTAssertTrue(controller.updateOptions(disableHaptics: true))
        XCTAssertTrue(controller.setMode(.alwaysOn))

        let reloaded = BatterySaverPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testThresholdValidationAndNoOpSaveGuards() {
        let store = InMemoryBatterySaverPreferencesStore()
        let controller = BatterySaverPreferencesController(store: store)

        XCTAssertTrue(controller.setMode(.auto))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setAutoThresholdPercent(0))
        XCTAssertEqual(controller.lastError, .invalidThreshold)
        XCTAssertFalse(controller.setAutoThresholdPercent(55))
        XCTAssertEqual(controller.lastError, .invalidThreshold)
        XCTAssertFalse(controller.setAutoThresholdPercent(22))
        XCTAssertEqual(controller.lastError, .invalidThreshold)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setAutoThresholdPercent(25))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setAutoThresholdPercent(25))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "BatterySaverCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.batterySaverPreferences.v1"
        defaults.set(Data("corrupt".utf8), forKey: key)

        let store = UserDefaultsBatterySaverPreferencesStore(userDefaults: defaults, key: key)
        let controller = BatterySaverPreferencesController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setMode(.off))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setAutoThresholdPercent(30))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setMode(.off))
        XCTAssertFalse(controller.effectivePolicy(batteryPercent: 1, isCharging: false, systemLowPowerMode: true).isActive)
    }

    func testUserDefaultsRejectsInvalidThresholdStepAsCorrupted() throws {
        let suiteName = "BatterySaverInvalidStepTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.batterySaverPreferences.v1"
        let invalidSnapshot = BatterySaverPreferencesSnapshot(
            mode: .auto,
            autoThresholdPercent: 17
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsBatterySaverPreferencesStore(userDefaults: defaults, key: key)
        let controller = BatterySaverPreferencesController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
