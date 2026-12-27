import XCTest
@testable import PuzzleGameCore

final class DisplayRefreshPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryDisplayRefreshPreferencesStore()
        let controller = DisplayRefreshPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .adaptive)
        XCTAssertTrue(controller.snapshot.throttleInLowPowerMode)
        XCTAssertTrue(controller.snapshot.throttleOnThermalPressure)
        XCTAssertTrue(controller.snapshot.dropToIdleRateWhenPaused)
        XCTAssertEqual(controller.snapshot.idleFramesPerSecond, 15)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.adaptive))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMode(.locked60))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setMode(.locked60))
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setIdleFramesPerSecond(5))
        XCTAssertEqual(controller.snapshot.idleFramesPerSecond, DisplayRefreshIdleRateBounds.minFPS)
        XCTAssertEqual(store.saveCallCount, 2)

        XCTAssertTrue(controller.setIdleFramesPerSecond(99))
        XCTAssertEqual(controller.snapshot.idleFramesPerSecond, DisplayRefreshIdleRateBounds.maxFPS)
        XCTAssertEqual(store.saveCallCount, 3)
    }

    func testEffectiveTargetFramesPerSecondPolicy() {
        let adaptive = DisplayRefreshPreferencesSnapshot.default
        XCTAssertEqual(adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 120), 120)
        XCTAssertEqual(adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 60), 60)
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 120, isLowPowerMode: true),
            60
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 120, thermalState: .serious),
            60
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 120, thermalState: .critical),
            30
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 60, isLowPowerMode: true),
            30
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 60, thermalState: .serious),
            30
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 120, isPaused: true),
            15
        )
        XCTAssertEqual(
            adaptive.effectiveTargetFramesPerSecond(deviceMaxFramesPerSecond: 10, isPaused: true),
            15
        )

        let unthrottled = DisplayRefreshPreferencesSnapshot(
            mode: .locked120,
            throttleInLowPowerMode: false,
            throttleOnThermalPressure: false,
            dropToIdleRateWhenPaused: false,
            idleFramesPerSecond: 20
        )
        XCTAssertEqual(
            unthrottled.effectiveTargetFramesPerSecond(
                deviceMaxFramesPerSecond: 120,
                isLowPowerMode: true,
                thermalState: .critical,
                isPaused: true
            ),
            120
        )
    }

    func testUserDefaultsRoundTripAndCorruptedIdleRateDecoding() throws {
        let suiteName = "DisplayRefreshPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "displayRefresh.test"
        let store = UserDefaultsDisplayRefreshPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = DisplayRefreshPreferencesSnapshot(
            mode: .powerSaving30,
            throttleInLowPowerMode: false,
            throttleOnThermalPressure: true,
            dropToIdleRateWhenPaused: true,
            idleFramesPerSecond: 20
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"mode":"adaptive","throttleInLowPowerMode":true,"throttleOnThermalPressure":true,"dropToIdleRateWhenPaused":true,"idleFramesPerSecond":5}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case DisplayRefreshPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryDisplayRefreshPreferencesStore()
        store.forcedLoadError = .corruptedData("bad payload")
        let controller = DisplayRefreshPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("bad payload"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setThrottleInLowPowerMode(false))
        XCTAssertTrue(controller.snapshot.throttleInLowPowerMode)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
