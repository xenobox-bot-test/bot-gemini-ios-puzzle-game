import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeReminderScheduleTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.daily.challenge.reminder.schedule.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testScheduleConfigurationAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_challenge_reminder_schedule.v1"
        let store = UserDefaultsDailyChallengeReminderScheduleStore(userDefaults: defaults, key: key)
        let controller = DailyChallengeReminderScheduleController(store: store)

        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.statusSummary, "Reminders off")
        XCTAssertEqual(controller.snapshot.activeDaysSummary, "Every day")

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.setReminderTime(hour: 19, minute: 30))
        XCTAssertTrue(controller.setActiveWeekdays([.monday, .tuesday, .wednesday, .thursday, .friday]))
        XCTAssertEqual(controller.snapshot.activeDaysSummary, "Weekdays")
        XCTAssertEqual(controller.snapshot.statusSummary, "19:30 · Weekdays")
        XCTAssertTrue(controller.willNotifyCheck(on: .monday))
        XCTAssertFalse(controller.willNotifyCheck(on: .sunday))
        XCTAssertNil(controller.lastError)

        let reloaded = DailyChallengeReminderScheduleController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, DailyChallengeReminderScheduleSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndQuietHoursConflictGuards() {
        let store = CountingDailyChallengeReminderScheduleStore()
        let controller = DailyChallengeReminderScheduleController(store: store)

        XCTAssertFalse(controller.setReminderTime(hour: 24, minute: 0))
        XCTAssertEqual(controller.lastError, .invalidTime)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setActiveWeekdays([]))
        XCTAssertEqual(controller.lastError, .emptyWeekdays)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setActiveWeekdays([.friday]))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertFalse(controller.toggleWeekday(.friday))
        XCTAssertEqual(controller.lastError, .emptyWeekdays)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(
            controller.setQuietHours(
                enabled: true,
                start: DailyChallengeReminderTime(hour: 22, minute: 0),
                end: DailyChallengeReminderTime(hour: 10, minute: 0)
            )
        )
        XCTAssertEqual(store.saveCallCount, 2)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.lastError, .quietHoursConflict)
        XCTAssertEqual(store.saveCallCount, 2)

        XCTAssertTrue(controller.setReminderTime(hour: 12, minute: 15))
        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertNil(controller.lastError)

        XCTAssertFalse(controller.setReminderTime(hour: 23, minute: 0))
        XCTAssertEqual(controller.lastError, .quietHoursConflict)
        XCTAssertEqual(controller.snapshot.reminderTime, DailyChallengeReminderTime(hour: 12, minute: 15))

        XCTAssertFalse(
            controller.setQuietHours(
                enabled: true,
                start: DailyChallengeReminderTime(hour: 11, minute: 0),
                end: DailyChallengeReminderTime(hour: 14, minute: 0)
            )
        )
        XCTAssertEqual(controller.lastError, .quietHoursConflict)
    }

    func testNoOpSaveGuardAndSaveFailureHandling() {
        let store = CountingDailyChallengeReminderScheduleStore()
        let controller = DailyChallengeReminderScheduleController(store: store)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertTrue(controller.setReminderTime(hour: 9, minute: 0))
        XCTAssertTrue(controller.setActiveWeekdays(Set(DailyChallengeReminderWeekday.allCases)))
        XCTAssertTrue(controller.setQuietHours(enabled: false))
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertEqual(controller.lastError, .saveFailed)

        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedPersistenceRejected() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_challenge_reminder_schedule.corrupted.v1"
        let store = UserDefaultsDailyChallengeReminderScheduleStore(userDefaults: defaults, key: key)

        defaults.set(Data("not-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeReminderScheduleError, .corruptedData)
        }
        let invalidController = DailyChallengeReminderScheduleController(store: store)
        XCTAssertEqual(invalidController.lastError, .corruptedData)
        XCTAssertEqual(invalidController.snapshot, DailyChallengeReminderScheduleSnapshot())

        let emptyWeekdays = DailyChallengeReminderScheduleSnapshot(activeWeekdays: [])
        let emptyData = try! JSONEncoder().encode(emptyWeekdays)
        defaults.set(emptyData, forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeReminderScheduleError, .corruptedData)
        }

        let conflicting = DailyChallengeReminderScheduleSnapshot(
            isEnabled: true,
            reminderTime: DailyChallengeReminderTime(hour: 23, minute: 0),
            activeWeekdays: [.monday],
            quietHoursEnabled: true,
            quietStartTime: DailyChallengeReminderTime(hour: 22, minute: 0),
            quietEndTime: DailyChallengeReminderTime(hour: 7, minute: 0)
        )
        let conflictingData = try! JSONEncoder().encode(conflicting)
        defaults.set(conflictingData, forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeReminderScheduleError, .corruptedData)
        }
    }

    func testCorruptedDataBlocksMutationsUntilReset() {
        let store = CountingDailyChallengeReminderScheduleStore()
        store.shouldFailLoad = true
        let controller = DailyChallengeReminderScheduleController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.setReminderTime(hour: 18, minute: 0))
        XCTAssertFalse(controller.toggleWeekday(.sunday))
        XCTAssertFalse(controller.setActiveWeekdays([.monday]))
        XCTAssertFalse(controller.setQuietHours(enabled: true))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(store.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(store.saveCallCount, 2)
    }
}

private extension DailyChallengeReminderScheduleController {
    func willNotifyCheck(on weekday: DailyChallengeReminderWeekday) -> Bool {
        snapshot.willNotify(on: weekday)
    }
}

private final class CountingDailyChallengeReminderScheduleStore: DailyChallengeReminderScheduleStore {
    var storedSnapshot: DailyChallengeReminderScheduleSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> DailyChallengeReminderScheduleSnapshot? {
        if shouldFailLoad {
            throw DailyChallengeReminderScheduleError.corruptedData
        }
        return storedSnapshot
    }

    func save(_ snapshot: DailyChallengeReminderScheduleSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw DailyChallengeReminderScheduleError.saveFailed
        }
        storedSnapshot = snapshot
    }
}
