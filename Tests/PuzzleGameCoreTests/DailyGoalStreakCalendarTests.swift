import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyGoalStreakCalendarTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.daily.goal.streak.calendar.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordProgressProtectionStreakCalculationAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_goal_streak_calendar.v1"
        let store = UserDefaultsDailyGoalStreakCalendarStore(userDefaults: defaults, key: key)
        let controller = DailyGoalStreakCalendarController(store: store, defaultDailyGoalGames: 3)

        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-20", completedGames: 3))
        XCTAssertTrue(controller.markProtected(dayKey: "2026-12-21"))
        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-22", completedGames: 4))
        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-24", completedGames: 2))
        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-25", completedGames: 3))

        XCTAssertEqual(controller.snapshot.totalCompletedDays, 3)
        XCTAssertEqual(controller.snapshot.totalProtectedDays, 1)
        XCTAssertEqual(controller.snapshot.currentStreak(asOfDayKey: "2026-12-22"), 3)
        XCTAssertEqual(controller.snapshot.currentStreak(asOfDayKey: "2026-12-25"), 1)
        XCTAssertEqual(controller.snapshot.longestStreak, 3)
        XCTAssertEqual(controller.snapshot.recentDays(endingAt: "2026-12-25", count: 7).count, 7)

        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-21", completedGames: 3))
        XCTAssertEqual(controller.snapshot.entriesByDay["2026-12-21"]?.status, .completed)

        let reloaded = DailyGoalStreakCalendarController(store: store, defaultDailyGoalGames: 3)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.updateDailyGoal(5))
        XCTAssertEqual(reloaded.snapshot.dailyGoalGames, 5)

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_goal_streak_calendar.corrupt.v1"
        let broken = Data("not-json".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsDailyGoalStreakCalendarStore(userDefaults: defaults, key: key)
        let controller = DailyGoalStreakCalendarController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordProgress(dayKey: "2026-12-27", completedGames: 3))
        XCTAssertFalse(controller.markProtected(dayKey: "2026-12-27"))
        XCTAssertFalse(controller.updateDailyGoal(4))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let badSnapshot = DailyGoalStreakCalendarSnapshot(
            entriesByDay: [
                "2026-02-30": DailyGoalStreakCalendarEntry(
                    dayKey: "2026-02-30",
                    status: .completed,
                    completedGames: 3,
                    goalGames: 3
                )
            ],
            dailyGoalGames: 3
        )
        let badData = try JSONEncoder().encode(badSnapshot)
        defaults.set(badData, forKey: key)
        let badController = DailyGoalStreakCalendarController(store: store)
        XCTAssertEqual(badController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), badData)

        badController.reset()
        XCTAssertNil(badController.lastError)
        XCTAssertFalse(badController.recordProgress(dayKey: "2026-13-01", completedGames: 1))
        XCTAssertEqual(badController.lastError, .invalidDayKey)
        XCTAssertFalse(badController.updateDailyGoal(0))
        XCTAssertEqual(badController.lastError, .invalidGoal)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: DailyGoalStreakCalendarStore {
            var stored: DailyGoalStreakCalendarSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> DailyGoalStreakCalendarSnapshot? {
                stored
            }

            func save(_ snapshot: DailyGoalStreakCalendarSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = DailyGoalStreakCalendarController(store: store, defaultDailyGoalGames: 3)
        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-26", completedGames: 3))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = DailyGoalStreakCalendarError.saveFailed
        XCTAssertFalse(controller.recordProgress(dayKey: "2026-12-27", completedGames: 3))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.recordProgress(dayKey: "2026-12-26", completedGames: 3))
        XCTAssertFalse(controller.markProtected(dayKey: "2026-12-26"))
        XCTAssertFalse(controller.updateDailyGoal(3))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordProgress(dayKey: "2026-12-27", completedGames: 3))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = DailyGoalStreakCalendarCardView(
            snapshot: DailyGoalStreakCalendarSnapshot(),
            asOfDayKey: "2026-12-27"
        )
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        let entries: [String: DailyGoalStreakCalendarEntry] = [
            "2026-12-25": DailyGoalStreakCalendarEntry(dayKey: "2026-12-25", status: .completed, completedGames: 3, goalGames: 3),
            "2026-12-26": DailyGoalStreakCalendarEntry(dayKey: "2026-12-26", status: .protected, completedGames: 1, goalGames: 3),
            "2026-12-27": DailyGoalStreakCalendarEntry(dayKey: "2026-12-27", status: .completed, completedGames: 3, goalGames: 3)
        ]
        let streaking = DailyGoalStreakCalendarCardView(
            snapshot: DailyGoalStreakCalendarSnapshot(entriesByDay: entries, dailyGoalGames: 3),
            asOfDayKey: "2026-12-27"
        )
        XCTAssertEqual(streaking.visualState, .streaking)
        XCTAssertEqual(streaking.currentStreak, 3)
        _ = streaking.body

        let banner = DailyGoalStreakCalendarErrorBannerView(error: .invalidDayKey, onReset: {})
        _ = banner.body
    }
    #endif
}
