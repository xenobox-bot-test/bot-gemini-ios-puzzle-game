import XCTest
@testable import PuzzleGameCore

final class SwitchControlPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySwitchControlPreferencesStore()
        let controller = SwitchControlPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.scanMode, .autoScan)
        XCTAssertEqual(controller.snapshot.scanIntervalSeconds, 1.2, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.dwellConfirmSeconds, 0.5, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.loopCount, 3)
        XCTAssertTrue(controller.snapshot.pauseAfterMove)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setScanIntervalSeconds(9.0))
        XCTAssertEqual(controller.snapshot.scanIntervalSeconds, SwitchControlBounds.maxScanIntervalSeconds, accuracy: 0.001)
        XCTAssertTrue(controller.setDwellConfirmSeconds(.nan))
        XCTAssertEqual(controller.snapshot.dwellConfirmSeconds, 0.5, accuracy: 0.001)
        XCTAssertTrue(controller.setLoopCount(12))
        XCTAssertEqual(controller.snapshot.loopCount, SwitchControlBounds.maxLoopCount)
    }

    func testSelectionConfirmationAndScanStopRules() {
        let disabled = SwitchControlPreferencesSnapshot.default
        XCTAssertFalse(disabled.shouldConfirmSelection(heldSeconds: 5.0))
        XCTAssertTrue(disabled.shouldStopScanning(completedLoops: 0))

        let auto = SwitchControlPreferencesSnapshot(
            enabled: true,
            scanMode: .autoScan,
            scanIntervalSeconds: 1.0,
            dwellConfirmSeconds: 0.6,
            loopCount: 2,
            pauseAfterMove: true
        )
        XCTAssertFalse(auto.shouldConfirmSelection(heldSeconds: 0.59))
        XCTAssertFalse(auto.shouldConfirmSelection(heldSeconds: .nan))
        XCTAssertTrue(auto.shouldConfirmSelection(heldSeconds: 0.6))
        XCTAssertFalse(auto.shouldStopScanning(completedLoops: 1))
        XCTAssertTrue(auto.shouldStopScanning(completedLoops: 2))

        let manual = SwitchControlPreferencesSnapshot(
            enabled: true,
            scanMode: .manualStep,
            scanIntervalSeconds: 1.0,
            dwellConfirmSeconds: 0.4,
            loopCount: 5,
            pauseAfterMove: false
        )
        XCTAssertTrue(manual.shouldStopScanning(completedLoops: 0))
    }

    func testUserDefaultsRoundTripAndCorruptedLoopDecoding() throws {
        let suiteName = "SwitchControlPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "switchControl.test"
        let store = UserDefaultsSwitchControlPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = SwitchControlPreferencesSnapshot(
            enabled: true,
            scanMode: .manualStep,
            scanIntervalSeconds: 2.0,
            dwellConfirmSeconds: 0.8,
            loopCount: 4,
            pauseAfterMove: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"scanMode":"autoScan","scanIntervalSeconds":1.5,"dwellConfirmSeconds":0.5,"loopCount":9,"pauseAfterMove":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SwitchControlPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemorySwitchControlPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = SwitchControlPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setScanMode(.manualStep))
        XCTAssertEqual(controller.snapshot.scanMode, .autoScan)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
