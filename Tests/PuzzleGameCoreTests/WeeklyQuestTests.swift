import Foundation
import XCTest
@testable import PuzzleGameCore

final class WeeklyQuestTests: XCTestCase {
    func testProgressClaimAndWeekRollover() {
        let week1 = Date(timeIntervalSince1970: 1_700_000_000)
        let week2 = week1.addingTimeInterval(86_400 * 7)
        var snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: week1))

        snapshot.recordProgress(metric: .gamesCompleted, delta: 4, on: week1)
        XCTAssertEqual(snapshot.claimReward(questID: "weekly.games.10", on: week1), .failure(.questIncomplete))

        snapshot.recordProgress(metric: .gamesCompleted, delta: 10, on: week1)
        XCTAssertEqual(snapshot.completedCount, 1)
        XCTAssertEqual(snapshot.claimReward(questID: "weekly.games.10", on: week1), .success(150))
        XCTAssertEqual(snapshot.claimReward(questID: "weekly.games.10", on: week1), .failure(.questAlreadyClaimed))

        snapshot.rolloverIfNeeded(for: week2)
        XCTAssertEqual(snapshot.completedCount, 0)
        XCTAssertEqual(snapshot.claimedCount, 0)
        XCTAssertEqual(snapshot.weekKey, WeeklyQuestCalendar.weekKey(for: week2))
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "WeeklyQuestTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.weekly_quests.v1"
        let store = UserDefaultsWeeklyQuestStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let snapshot = WeeklyQuestSnapshot(weekKey: "2026-W52")
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? WeeklyQuestError, .corruptedData)
        }

        let future = WeeklyQuestSnapshot(schemaVersion: 3, weekKey: "2026-W52")
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? WeeklyQuestError, .unsupportedSchemaVersion(3))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerClaimErrorsAndReset() {
        let store = InMemoryWeeklyQuestStore()
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let controller = WeeklyQuestController(store: store, referenceDate: date)

        XCTAssertNil(controller.claim(questID: "unknown", on: date))
        XCTAssertEqual(controller.lastError, .questNotFound)

        controller.record(metric: .mergeCount, delta: 250, on: date)
        XCTAssertEqual(controller.claim(questID: "weekly.merges.250", on: date), 100)
        XCTAssertNil(controller.lastError)

        controller.reset(referenceDate: date)
        XCTAssertEqual(controller.snapshot.completedCount, 0)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testWeeklyQuestCardHeaderSummary() {
        var snapshot = WeeklyQuestSnapshot(weekKey: "2026-W52")
        snapshot.recordProgress(metric: .scoreTotal, delta: 10_000, on: Date(timeIntervalSince1970: 1_798_000_000))
        let card = WeeklyQuestCardView(snapshot: snapshot)
        XCTAssertEqual(card.headerSummary, "1/3 done")
    }
    #endif

    func testRolloverIgnoresEarlierWeekClockSkew() {
        let week2 = Date(timeIntervalSince1970: 1_700_000_000 + 86_400 * 7)
        let week1 = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: week2))
        snapshot.recordProgress(metric: .gamesCompleted, delta: 3, on: week2)
        snapshot.rolloverIfNeeded(for: week1)
        XCTAssertEqual(snapshot.weekKey, WeeklyQuestCalendar.weekKey(for: week2))
        XCTAssertEqual(snapshot.quests.first(where: { $0.id == "weekly.games.10" })?.progressValue, 3)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingWeeklyQuestStore: WeeklyQuestStore {
            var stored: WeeklyQuestSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> WeeklyQuestSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: WeeklyQuestSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                loadError = nil
                saveError = nil
            }
        }

        let date = Date(timeIntervalSince1970: 1_700_000_000)

        let corruptedStore = FailingWeeklyQuestStore()
        corruptedStore.loadError = WeeklyQuestError.corruptedData
        let corruptedController = WeeklyQuestController(store: corruptedStore, referenceDate: date)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.record(metric: .mergeCount, delta: 250, on: date)
        XCTAssertNil(corruptedController.claim(questID: "weekly.merges.250", on: date))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot.completedCount, 0)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset(referenceDate: date)
        XCTAssertNil(corruptedController.lastError)
        corruptedController.record(metric: .mergeCount, delta: 250, on: date)
        XCTAssertEqual(corruptedStore.saveCalls, 1)
        XCTAssertEqual(corruptedController.snapshot.completedCount, 1)

        let saveFailStore = FailingWeeklyQuestStore()
        let saveFailController = WeeklyQuestController(store: saveFailStore, referenceDate: date)
        saveFailController.record(metric: .mergeCount, delta: 250, on: date)
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "WeeklyQuestTests", code: 1)
        XCTAssertNil(saveFailController.claim(questID: "weekly.merges.250", on: date))
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpRecordSkipsSaveAndPreservesLastError() {
        final class CountingWeeklyQuestStore: WeeklyQuestStore {
            var stored: WeeklyQuestSnapshot?
            var saveCalls = 0

            func load() throws -> WeeklyQuestSnapshot? {
                stored
            }

            func save(_ snapshot: WeeklyQuestSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let date = Date(timeIntervalSince1970: 1_765_000_000)
        let store = CountingWeeklyQuestStore()
        let controller = WeeklyQuestController(store: store, referenceDate: date)

        XCTAssertNil(controller.claim(questID: "weekly.missing", on: date))
        let errorBeforeNoOp = controller.lastError
        XCTAssertNotNil(errorBeforeNoOp)

        controller.record(metric: .mergeCount, delta: 0, on: date)
        XCTAssertEqual(store.saveCalls, 0)
        XCTAssertEqual(controller.lastError, errorBeforeNoOp)

        controller.record(metric: .mergeCount, delta: -5, on: date)
        XCTAssertEqual(store.saveCalls, 0)
        XCTAssertEqual(controller.lastError, errorBeforeNoOp)

        controller.record(metric: .mergeCount, delta: 250, on: date)
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.completedCount, 1)
    }
}
