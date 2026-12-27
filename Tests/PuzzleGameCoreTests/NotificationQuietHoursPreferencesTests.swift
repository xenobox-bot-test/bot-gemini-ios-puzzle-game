import XCTest
@testable import PuzzleGameCore

final class NotificationQuietHoursPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryNotificationQuietHoursPreferencesStore()
        let controller = NotificationQuietHoursPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.startHour, 22)
        XCTAssertEqual(controller.snapshot.endHour, 7)
        XCTAssertTrue(controller.snapshot.allowStreakUrgentBypass)
        XCTAssertFalse(controller.snapshot.muteSoundAndBadgeOnly)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testQuietWindowOvernightSameDayAndSuppressionRules() {
        let overnight = NotificationQuietHoursPreferencesSnapshot(
            enabled: true,
            startHour: 22,
            endHour: 7,
            allowStreakUrgentBypass: true,
            muteSoundAndBadgeOnly: false
        )
        XCTAssertFalse(overnight.isWithinQuietWindow(hour: -1))
        XCTAssertFalse(overnight.isWithinQuietWindow(hour: 24))
        XCTAssertTrue(overnight.isWithinQuietWindow(hour: 22))
        XCTAssertTrue(overnight.isWithinQuietWindow(hour: 3))
        XCTAssertFalse(overnight.isWithinQuietWindow(hour: 7))
        XCTAssertFalse(overnight.isWithinQuietWindow(hour: 12))
        XCTAssertTrue(overnight.shouldSuppressNotification(hour: 23, isStreakUrgent: false))
        XCTAssertFalse(overnight.shouldSuppressNotification(hour: 23, isStreakUrgent: true))

        let daytime = NotificationQuietHoursPreferencesSnapshot(
            enabled: true,
            startHour: 9,
            endHour: 17,
            allowStreakUrgentBypass: false,
            muteSoundAndBadgeOnly: true
        )
        XCTAssertTrue(daytime.isWithinQuietWindow(hour: 9))
        XCTAssertTrue(daytime.isWithinQuietWindow(hour: 16))
        XCTAssertFalse(daytime.isWithinQuietWindow(hour: 17))
        XCTAssertFalse(daytime.shouldSuppressNotification(hour: 12, isStreakUrgent: true))

        let emptyWindow = NotificationQuietHoursPreferencesSnapshot(enabled: true, startHour: 10, endHour: 10)
        XCTAssertFalse(emptyWindow.isWithinQuietWindow(hour: 10))
    }

    @MainActor
    func testHourValidationAndPersistenceFailure() {
        let store = InMemoryNotificationQuietHoursPreferencesStore()
        let controller = NotificationQuietHoursPreferencesController(store: store)

        XCTAssertFalse(controller.setStartHour(-1))
        XCTAssertEqual(controller.error, .invalidHour(-1))
        XCTAssertFalse(controller.setEndHour(24))
        XCTAssertEqual(controller.error, .invalidHour(24))
        XCTAssertEqual(controller.snapshot.startHour, 22)
        XCTAssertEqual(controller.snapshot.endHour, 7)

        XCTAssertTrue(controller.setStartHour(23))
        XCTAssertTrue(controller.setEndHour(6))
        XCTAssertNil(controller.error)

        store.saveError = .persistenceFailure("disk full")
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.error, .persistenceFailure("disk full"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndInvalidHourDecodeRejection() {
        let suiteName = "NotificationQuietHoursPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.notification_quiet_hours_preferences"
        let store = UserDefaultsNotificationQuietHoursPreferencesStore(userDefaults: defaults, key: key)
        let controller = NotificationQuietHoursPreferencesController(store: store)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.setStartHour(21))
        XCTAssertTrue(controller.setEndHour(8))
        XCTAssertTrue(controller.setAllowStreakUrgentBypass(false))
        XCTAssertTrue(controller.setMuteSoundAndBadgeOnly(true))

        let reloaded = NotificationQuietHoursPreferencesController(store: store)
        XCTAssertTrue(reloaded.snapshot.enabled)
        XCTAssertEqual(reloaded.snapshot.startHour, 21)
        XCTAssertEqual(reloaded.snapshot.endHour, 8)
        XCTAssertFalse(reloaded.snapshot.allowStreakUrgentBypass)
        XCTAssertTrue(reloaded.snapshot.muteSoundAndBadgeOnly)

        let invalidPayload = #"{"enabled":true,"startHour":25,"endHour":7,"allowStreakUrgentBypass":true,"muteSoundAndBadgeOnly":false}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = NotificationQuietHoursPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setStartHour(20))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setEnabled(true))
        XCTAssertTrue(corrupted.snapshot.enabled)
    }
}
