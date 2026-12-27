import XCTest
@testable import PuzzleGameCore

final class AutoPausePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryAutoPausePreferencesStore()
        let controller = AutoPausePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.pauseOnAppBackground)
        XCTAssertTrue(controller.snapshot.pauseOnSystemInterruption)
        XCTAssertFalse(controller.snapshot.pauseOnIdleTimeout)
        XCTAssertEqual(controller.snapshot.idleTimeoutSeconds, 60)
        XCTAssertFalse(controller.snapshot.pauseOnLowBattery)
        XCTAssertEqual(controller.snapshot.enabledTriggers, [.appBackground, .systemInterruption])

        XCTAssertTrue(controller.setPauseOnAppBackground(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPauseOnLowBattery(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setPauseOnLowBattery(true))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testShouldAutoPauseAcrossTriggersAndIdleBounds() {
        let idleEnabled = AutoPausePreferencesSnapshot(
            pauseOnAppBackground: false,
            pauseOnSystemInterruption: true,
            pauseOnIdleTimeout: true,
            idleTimeoutSeconds: 45,
            pauseOnLowBattery: true
        )
        XCTAssertFalse(idleEnabled.shouldAutoPause(trigger: .appBackground))
        XCTAssertTrue(idleEnabled.shouldAutoPause(trigger: .systemInterruption))
        XCTAssertTrue(idleEnabled.shouldAutoPause(trigger: .lowBattery))
        XCTAssertFalse(idleEnabled.shouldAutoPause(trigger: .idleTimeout, idleElapsedSeconds: -10))
        XCTAssertFalse(idleEnabled.shouldAutoPause(trigger: .idleTimeout, idleElapsedSeconds: 44))
        XCTAssertTrue(idleEnabled.shouldAutoPause(trigger: .idleTimeout, idleElapsedSeconds: 45))
        XCTAssertEqual(idleEnabled.enabledTriggers, [.systemInterruption, .idleTimeout, .lowBattery])

        let idleDisabled = AutoPausePreferencesSnapshot(
            pauseOnIdleTimeout: false,
            idleTimeoutSeconds: 15
        )
        XCTAssertFalse(idleDisabled.shouldAutoPause(trigger: .idleTimeout, idleElapsedSeconds: 999))
    }

    @MainActor
    func testIdleTimeoutValidationAndPersistenceFailure() {
        let store = InMemoryAutoPausePreferencesStore()
        let controller = AutoPausePreferencesController(store: store)

        XCTAssertFalse(controller.setIdleTimeoutSeconds(10))
        XCTAssertEqual(controller.error, .invalidIdleTimeout(10))
        XCTAssertFalse(controller.setIdleTimeoutSeconds(22))
        XCTAssertEqual(controller.error, .invalidIdleTimeout(22))
        XCTAssertFalse(controller.setIdleTimeoutSeconds(315))
        XCTAssertEqual(controller.error, .invalidIdleTimeout(315))
        XCTAssertEqual(controller.snapshot.idleTimeoutSeconds, 60)

        XCTAssertTrue(controller.setIdleTimeoutSeconds(120))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.idleTimeoutSeconds, 120)

        store.saveError = .persistenceFailure("disk full")
        XCTAssertFalse(controller.setPauseOnIdleTimeout(true))
        XCTAssertFalse(controller.snapshot.pauseOnIdleTimeout)
        XCTAssertEqual(controller.error, .persistenceFailure("disk full"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndInvalidDecodeRejection() {
        let suiteName = "AutoPausePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.auto_pause_preferences"
        let store = UserDefaultsAutoPausePreferencesStore(userDefaults: defaults, key: key)
        let controller = AutoPausePreferencesController(store: store)

        XCTAssertTrue(controller.setPauseOnAppBackground(false))
        XCTAssertTrue(controller.setPauseOnIdleTimeout(true))
        XCTAssertTrue(controller.setIdleTimeoutSeconds(90))
        XCTAssertTrue(controller.setPauseOnLowBattery(true))

        let reloaded = AutoPausePreferencesController(store: store)
        XCTAssertFalse(reloaded.snapshot.pauseOnAppBackground)
        XCTAssertTrue(reloaded.snapshot.pauseOnIdleTimeout)
        XCTAssertEqual(reloaded.snapshot.idleTimeoutSeconds, 90)
        XCTAssertTrue(reloaded.snapshot.pauseOnLowBattery)

        let invalidPayload = #"{"pauseOnAppBackground":true,"pauseOnSystemInterruption":true,"pauseOnIdleTimeout":true,"idleTimeoutSeconds":20,"pauseOnLowBattery":false}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = AutoPausePreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setIdleTimeoutSeconds(60))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setPauseOnLowBattery(true))
        XCTAssertTrue(corrupted.snapshot.pauseOnLowBattery)
    }
}
