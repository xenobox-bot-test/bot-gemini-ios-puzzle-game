import XCTest
@testable import PuzzleGameCore

final class OfflinePlayPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryOfflinePlayPreferencesStore()
        let controller = OfflinePlayPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.offlineModeEnabled)
        XCTAssertEqual(controller.snapshot.cachePolicy, .balanced)
        XCTAssertEqual(controller.snapshot.reconnectBehavior, .autoUploadOnWiFi)
        XCTAssertTrue(controller.snapshot.queuePendingScores)
        XCTAssertEqual(controller.snapshot.maxQueuedSubmissions, 100)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setCachePolicy(.balanced))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setCachePolicy(.fullAssets))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setCachePolicy(.fullAssets))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testNetworkSyncAndQueueCapacityRules() {
        let wifiOnly = OfflinePlayPreferencesSnapshot(
            offlineModeEnabled: false,
            reconnectBehavior: .autoUploadOnWiFi,
            queuePendingScores: true,
            maxQueuedSubmissions: 50
        )
        XCTAssertFalse(wifiOnly.shouldAttemptNetworkSync(isOnline: false, isOnWiFi: false))
        XCTAssertFalse(wifiOnly.shouldAttemptNetworkSync(isOnline: true, isOnWiFi: false))
        XCTAssertTrue(wifiOnly.shouldAttemptNetworkSync(isOnline: true, isOnWiFi: true))
        XCTAssertFalse(wifiOnly.canQueueMoreSubmissions(currentQueuedCount: -1))
        XCTAssertTrue(wifiOnly.canQueueMoreSubmissions(currentQueuedCount: 49))
        XCTAssertFalse(wifiOnly.canQueueMoreSubmissions(currentQueuedCount: 50))

        let offline = OfflinePlayPreferencesSnapshot(
            offlineModeEnabled: true,
            reconnectBehavior: .autoUploadAlways,
            queuePendingScores: false,
            maxQueuedSubmissions: 50
        )
        XCTAssertFalse(offline.shouldAttemptNetworkSync(isOnline: true, isOnWiFi: true))
        XCTAssertFalse(offline.canQueueMoreSubmissions(currentQueuedCount: 0))

        let always = OfflinePlayPreferencesSnapshot(
            offlineModeEnabled: false,
            reconnectBehavior: .autoUploadAlways
        )
        XCTAssertTrue(always.shouldAttemptNetworkSync(isOnline: true, isOnWiFi: false))
    }

    @MainActor
    func testQueueLimitValidationAndPersistenceFailure() {
        let store = InMemoryOfflinePlayPreferencesStore()
        let controller = OfflinePlayPreferencesController(store: store)

        XCTAssertFalse(controller.setMaxQueuedSubmissions(5))
        XCTAssertEqual(controller.error, .invalidQueueLimit(5))
        XCTAssertFalse(controller.setMaxQueuedSubmissions(600))
        XCTAssertEqual(controller.error, .invalidQueueLimit(600))
        XCTAssertEqual(controller.snapshot.maxQueuedSubmissions, 100)

        XCTAssertTrue(controller.setMaxQueuedSubmissions(250))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.maxQueuedSubmissions, 250)

        store.saveError = .persistenceFailure("write error")
        XCTAssertFalse(controller.setOfflineModeEnabled(true))
        XCTAssertFalse(controller.snapshot.offlineModeEnabled)
        XCTAssertEqual(controller.error, .persistenceFailure("write error"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndOutOfBoundsDecodeRejection() {
        let suiteName = "OfflinePlayPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.offline_play_preferences"
        let store = UserDefaultsOfflinePlayPreferencesStore(userDefaults: defaults, key: key)
        let controller = OfflinePlayPreferencesController(store: store)

        XCTAssertTrue(controller.setOfflineModeEnabled(true))
        XCTAssertTrue(controller.setCachePolicy(.minimal))
        XCTAssertTrue(controller.setReconnectBehavior(.manualPrompt))
        XCTAssertTrue(controller.setQueuePendingScores(false))
        XCTAssertTrue(controller.setMaxQueuedSubmissions(40))

        let reloaded = OfflinePlayPreferencesController(store: store)
        XCTAssertTrue(reloaded.snapshot.offlineModeEnabled)
        XCTAssertEqual(reloaded.snapshot.cachePolicy, .minimal)
        XCTAssertEqual(reloaded.snapshot.reconnectBehavior, .manualPrompt)
        XCTAssertFalse(reloaded.snapshot.queuePendingScores)
        XCTAssertEqual(reloaded.snapshot.maxQueuedSubmissions, 40)

        let invalidPayload = #"{"offlineModeEnabled":false,"cachePolicy":"balanced","reconnectBehavior":"autoUploadOnWiFi","queuePendingScores":true,"maxQueuedSubmissions":2}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = OfflinePlayPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setOfflineModeEnabled(true))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setReconnectBehavior(.autoUploadAlways))
        XCTAssertEqual(corrupted.snapshot.reconnectBehavior, .autoUploadAlways)
    }

    func testEffectiveQueueLimitReflectsQueueToggleAndExtremeCounts() {
        let enabled = OfflinePlayPreferencesSnapshot(
            queuePendingScores: true,
            maxQueuedSubmissions: 25
        )
        XCTAssertEqual(enabled.effectiveQueueLimit, 25)
        XCTAssertTrue(enabled.canQueueMoreSubmissions(currentQueuedCount: 24))
        XCTAssertFalse(enabled.canQueueMoreSubmissions(currentQueuedCount: 25))
        XCTAssertFalse(enabled.canQueueMoreSubmissions(currentQueuedCount: Int.max))
        XCTAssertFalse(enabled.canQueueMoreSubmissions(currentQueuedCount: -1))

        let disabled = OfflinePlayPreferencesSnapshot(
            queuePendingScores: false,
            maxQueuedSubmissions: 25
        )
        XCTAssertEqual(disabled.effectiveQueueLimit, 0)
        XCTAssertFalse(disabled.canQueueMoreSubmissions(currentQueuedCount: 0))
    }
}
