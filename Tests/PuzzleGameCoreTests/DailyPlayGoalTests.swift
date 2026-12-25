import Foundation
import XCTest
@testable import PuzzleGameCore

private final class FailingDailyPlayGoalStore: DailyPlayGoalStore {
    var loadError: Error?
    var saveError: Error?
    var stored: DailyPlayGoalSnapshot?

    func load() throws -> DailyPlayGoalSnapshot? {
        if let loadError {
            throw loadError
        }
        return stored
    }

    func save(_ snapshot: DailyPlayGoalSnapshot) throws {
        if let saveError {
            throw saveError
        }
        stored = snapshot
    }

    func clear() {
        stored = nil
    }
}

final class DailyPlayGoalTests: XCTestCase {
    private func utcDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testConsecutiveDayStreakAndGapReset() {
        let day1 = utcDate(2026, 12, 20)
        let day2 = utcDate(2026, 12, 21)
        let day4 = utcDate(2026, 12, 23)

        var snapshot = DailyPlayGoalSnapshot(referenceDate: day1)
        XCTAssertEqual(DailyPlayGoalSnapshot.utcDayIdentifier(for: day1), "2026-12-20")

        let partial = snapshot.recordProgress(gamesDelta: 1, scoreDelta: 1_000, mergesDelta: 20, at: day1)
        XCTAssertFalse(partial)
        XCTAssertFalse(snapshot.currentDay.isCompleted)

        let completedDay1 = snapshot.recordProgress(gamesDelta: 2, scoreDelta: 1_500, mergesDelta: 25, at: day1)
        XCTAssertTrue(completedDay1)
        XCTAssertEqual(snapshot.currentStreak, 1)
        XCTAssertEqual(snapshot.bestStreak, 1)
        XCTAssertEqual(snapshot.totalCompletedDays, 1)

        let repeatedDay1 = snapshot.recordProgress(gamesDelta: 1, scoreDelta: 500, mergesDelta: 5, at: day1)
        XCTAssertFalse(repeatedDay1)
        XCTAssertEqual(snapshot.currentStreak, 1)

        let completedDay2 = snapshot.recordProgress(gamesDelta: 3, scoreDelta: 2_000, mergesDelta: 40, at: day2)
        XCTAssertTrue(completedDay2)
        XCTAssertEqual(snapshot.currentStreak, 2)
        XCTAssertEqual(snapshot.bestStreak, 2)
        XCTAssertEqual(snapshot.totalCompletedDays, 2)

        snapshot.advanceDayIfNeeded(to: day4)
        XCTAssertEqual(snapshot.currentStreak, 0)
        XCTAssertEqual(snapshot.bestStreak, 2)
        XCTAssertEqual(snapshot.totalCompletedDays, 2)
        XCTAssertEqual(snapshot.currentDay.gamesPlayed, 0)
    }

    func testUpdateTargetClampsAndReevaluatesCompletion() {
        let day1 = utcDate(2026, 12, 25)
        var snapshot = DailyPlayGoalSnapshot(referenceDate: day1)
        _ = snapshot.recordProgress(gamesDelta: 1, scoreDelta: 500, mergesDelta: 10, at: day1)
        XCTAssertFalse(snapshot.currentDay.isCompleted)

        let clampedTarget = DailyPlayGoalTarget(gamesTarget: 0, scoreTarget: -10, mergesTarget: 0)
        XCTAssertEqual(clampedTarget.gamesTarget, 1)
        XCTAssertEqual(clampedTarget.scoreTarget, 1)
        XCTAssertEqual(clampedTarget.mergesTarget, 1)

        snapshot.updateTarget(clampedTarget, at: day1)
        XCTAssertTrue(snapshot.currentDay.isCompleted)
        XCTAssertEqual(snapshot.currentStreak, 1)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "DailyPlayGoalTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "daily_goal_test_key"
        let store = UserDefaultsDailyPlayGoalStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let day1 = utcDate(2026, 12, 25)
        var snapshot = DailyPlayGoalSnapshot(referenceDate: day1)
        _ = snapshot.recordProgress(gamesDelta: 3, scoreDelta: 2_500, mergesDelta: 45, at: day1)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyPlayGoalStoreError, .corruptedData)
        }

        let future = DailyPlayGoalSnapshot(schemaVersion: 5, referenceDate: day1)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyPlayGoalStoreError, .unsupportedSchemaVersion(5))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerHandlesLoadAndSaveErrorsGracefully() {
        let failingStore = FailingDailyPlayGoalStore()
        failingStore.loadError = DailyPlayGoalStoreError.corruptedData
        failingStore.saveError = DailyPlayGoalStoreError.corruptedData

        let day1 = utcDate(2026, 12, 25)
        let controller = DailyPlayGoalController(store: failingStore, referenceDate: day1)
        XCTAssertEqual(controller.lastStoreError, .corruptedData)

        let justCompleted = controller.recordProgress(gamesDelta: 3, scoreDelta: 2_000, mergesDelta: 40, at: day1)
        XCTAssertTrue(justCompleted)
        XCTAssertEqual(controller.lastStoreError, .corruptedData)

        failingStore.saveError = nil
        _ = controller.recordProgress(gamesDelta: 1, at: day1)
        XCTAssertNil(controller.lastStoreError)
        XCTAssertEqual(failingStore.stored?.currentDay.gamesPlayed, 4)

        controller.reset(referenceDate: day1)
        XCTAssertNil(controller.lastStoreError)
        XCTAssertEqual(controller.snapshot.currentDay.gamesPlayed, 0)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDailyPlayGoalCardViewStates() {
        let day1 = utcDate(2026, 12, 25)
        var snapshot = DailyPlayGoalSnapshot(referenceDate: day1)
        let emptyCard = DailyPlayGoalCardView(snapshot: snapshot)
        XCTAssertEqual(emptyCard.completionBadgeText, "0%")
        XCTAssertEqual(emptyCard.streakBadgeText, "0d streak")
        XCTAssertEqual(emptyCard.cardBorderWidth, 1)

        _ = snapshot.recordProgress(gamesDelta: 3, scoreDelta: 2_000, mergesDelta: 40, at: day1)
        let doneCard = DailyPlayGoalCardView(snapshot: snapshot)
        XCTAssertEqual(doneCard.completionBadgeText, "Done")
        XCTAssertEqual(doneCard.streakBadgeText, "1d streak")
        XCTAssertEqual(doneCard.cardBorderWidth, 1.5)
        XCTAssertTrue(doneCard.accessibilitySummary.contains("completed"))
    }
    #endif
}
