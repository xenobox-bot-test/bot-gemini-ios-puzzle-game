import XCTest
@testable import PuzzleGameCore

@MainActor
final class DailyRewardNotificationPreferencesTests: XCTestCase {
    func testCategoriesQuietHoursWrapAroundAndPersistenceRoundTrip() throws {
        let suiteName = "DailyRewardNotificationPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsDailyRewardNotificationPreferencesStore(userDefaults: defaults)
        let controller = DailyRewardNotificationPreferencesController(store: store)

        XCTAssertTrue(controller.shouldDeliver(category: .loginBonus, atHour: 12, minute: 0))
        XCTAssertFalse(controller.shouldDeliver(category: .loginBonus, atHour: 23, minute: 30))
        XCTAssertFalse(controller.shouldDeliver(category: .loginBonus, atHour: 6, minute: 59))
        XCTAssertTrue(controller.shouldDeliver(category: .loginBonus, atHour: 7, minute: 0))

        XCTAssertTrue(controller.setCategory(.questChest, enabled: false))
        XCTAssertFalse(controller.shouldDeliver(category: .questChest, atHour: 12, minute: 0))

        XCTAssertTrue(controller.setQuietHours(enabled: true, startHour: 1, startMinute: 0, endHour: 5, endMinute: 30))
        XCTAssertFalse(controller.shouldDeliver(category: .loginBonus, atHour: 3, minute: 15))
        XCTAssertTrue(controller.shouldDeliver(category: .loginBonus, atHour: 5, minute: 30))

        let reloaded = DailyRewardNotificationPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndNoOpSaveGuards() {
        let store = InMemoryDailyRewardNotificationPreferencesStore()
        let controller = DailyRewardNotificationPreferencesController(store: store)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setQuietHours(enabled: true, startHour: 24, startMinute: 0, endHour: 7, endMinute: 0))
        XCTAssertEqual(controller.lastError, .invalidQuietHours)
        XCTAssertFalse(controller.setQuietHours(enabled: true, startHour: 22, startMinute: 60, endHour: 7, endMinute: 0))
        XCTAssertEqual(controller.lastError, .invalidQuietHours)
        XCTAssertFalse(controller.setQuietHours(enabled: true, startHour: 9, startMinute: 15, endHour: 9, endMinute: 15))
        XCTAssertEqual(controller.lastError, .emptyQuietWindow)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setDeliveryStyle(playSound: false))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setDeliveryStyle(playSound: false))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "DailyRewardNotificationCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.dailyRewardNotificationPreferences.v1"
        defaults.set(Data("invalid-json".utf8), forKey: key)

        let store = UserDefaultsDailyRewardNotificationPreferencesStore(userDefaults: defaults, key: key)
        let controller = DailyRewardNotificationPreferencesController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setCategory(.loginBonus, enabled: false))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.shouldDeliver(category: .loginBonus, atHour: 12, minute: 0))
    }

    func testUserDefaultsRejectsIdenticalQuietStartAndEndAsCorrupted() throws {
        let suiteName = "DailyRewardNotificationEmptyWindowTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.dailyRewardNotificationPreferences.v1"
        let invalidSnapshot = DailyRewardNotificationPreferencesSnapshot(
            quietHoursEnabled: true,
            quietStartHour: 8,
            quietStartMinute: 30,
            quietEndHour: 8,
            quietEndMinute: 30
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsDailyRewardNotificationPreferencesStore(userDefaults: defaults, key: key)
        let controller = DailyRewardNotificationPreferencesController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
