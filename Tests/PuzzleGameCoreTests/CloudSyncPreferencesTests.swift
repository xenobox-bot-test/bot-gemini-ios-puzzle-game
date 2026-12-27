import XCTest
@testable import PuzzleGameCore

@MainActor
final class CloudSyncPreferencesTests: XCTestCase {
    func testConflictResolutionShouldSyncNowAndPersistenceRoundTrip() throws {
        let suiteName = "CloudSyncPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsCloudSyncPreferencesStore(userDefaults: defaults)
        let controller = CloudSyncPreferencesController(store: store)

        XCTAssertEqual(controller.resolveConflict(localTimestampMs: 100, remoteTimestampMs: 200), .useRemote)
        XCTAssertEqual(controller.resolveConflict(localTimestampMs: 300, remoteTimestampMs: 200), .keepLocal)
        XCTAssertEqual(controller.resolveConflict(localTimestampMs: 200, remoteTimestampMs: 200), .promptUser)

        XCTAssertFalse(controller.snapshot.shouldSyncNow(isOnWifi: false, isBatteryLow: false, elapsedMinutes: 60))
        XCTAssertFalse(controller.snapshot.shouldSyncNow(isOnWifi: true, isBatteryLow: true, elapsedMinutes: 60))
        XCTAssertTrue(controller.snapshot.shouldSyncNow(isOnWifi: true, isBatteryLow: false, elapsedMinutes: 30))

        XCTAssertTrue(controller.setWifiOnly(false))
        XCTAssertTrue(controller.setConflictPolicy(.preferLocal))
        XCTAssertTrue(controller.setAutoSyncIntervalMinutes(15))
        XCTAssertTrue(controller.resolveConflict(localTimestampMs: 100, remoteTimestampMs: 999) == .keepLocal)

        let reloaded = CloudSyncPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationEmptyScopeAndNoOpSaveGuards() {
        let store = InMemoryCloudSyncPreferencesStore()
        let controller = CloudSyncPreferencesController(store: store)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setAutoSyncIntervalMinutes(4))
        XCTAssertEqual(controller.lastError, .invalidInterval)
        XCTAssertFalse(controller.setAutoSyncIntervalMinutes(1_441))
        XCTAssertEqual(controller.lastError, .invalidInterval)

        XCTAssertTrue(controller.setScope(.progress, included: false))
        XCTAssertTrue(controller.setScope(.settings, included: false))
        XCTAssertTrue(controller.setScope(.achievements, included: false))
        XCTAssertEqual(store.saveCallCount, 3)

        XCTAssertFalse(controller.setScope(.dailyStreaks, included: false))
        XCTAssertEqual(controller.lastError, .emptyScopeSelection)
        XCTAssertEqual(store.saveCallCount, 3)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertTrue(controller.setScope(.dailyStreaks, included: false))
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.lastError, .emptyScopeSelection)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "CloudSyncCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.cloudSyncPreferences.v1"
        defaults.set(Data("bad-json".utf8), forKey: key)

        let store = UserDefaultsCloudSyncPreferencesStore(userDefaults: defaults, key: key)
        let controller = CloudSyncPreferencesController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setWifiOnly(false))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setAutoSyncIntervalMinutes(60))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setWifiOnly(false))
        XCTAssertFalse(controller.snapshot.wifiOnly)
    }

    func testUserDefaultsRejectsEnabledSyncWithEmptyScopesAsCorrupted() throws {
        let suiteName = "CloudSyncEmptyScopesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.cloudSyncPreferences.v1"
        let invalidSnapshot = CloudSyncPreferencesSnapshot(
            isEnabled: true,
            includedScopes: []
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsCloudSyncPreferencesStore(userDefaults: defaults, key: key)
        let controller = CloudSyncPreferencesController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
