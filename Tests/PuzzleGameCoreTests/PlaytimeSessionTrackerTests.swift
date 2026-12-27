import Foundation
import XCTest
@testable import PuzzleGameCore

final class PlaytimeSessionTrackerTests: XCTestCase {
    func testSessionLifecycleDailyRolloverAndLimit() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let day2 = day1.addingTimeInterval(86_400)
        let controller = PlaytimeSessionController(
            store: InMemoryPlaytimeSessionStore(),
            dailyLimitSeconds: 600,
            referenceDate: day1
        )

        XCTAssertFalse(controller.recordDuration(seconds: 0, on: day1))
        XCTAssertEqual(controller.lastError, .invalidDuration)

        controller.startSession(at: day1)
        XCTAssertTrue(controller.isSessionActive)
        let elapsed = controller.endSession(at: day1.addingTimeInterval(600))
        XCTAssertEqual(elapsed, 600)
        XCTAssertFalse(controller.isSessionActive)
        XCTAssertTrue(controller.snapshot.isDailyLimitReached)
        XCTAssertEqual(controller.snapshot.remainingSecondsToday, 0)
        XCTAssertEqual(controller.snapshot.lifetimeSeconds, 600)

        XCTAssertTrue(controller.recordDuration(seconds: 120, on: day2))
        XCTAssertEqual(controller.snapshot.todaySeconds, 120)
        XCTAssertEqual(controller.snapshot.lifetimeSeconds, 720)
        XCTAssertEqual(controller.snapshot.sessionCount, 2)
        XCTAssertFalse(controller.snapshot.isDailyLimitReached)
    }

    func testUserDefaultsPersistenceAndSchemaRecovery() throws {
        let suiteName = "PlaytimeSessionTrackerTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.playtime_session.v1"
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let store = UserDefaultsPlaytimeSessionStore(userDefaults: defaults, key: key)
        let first = PlaytimeSessionController(store: store, referenceDate: day1)
        XCTAssertTrue(first.recordDuration(seconds: 300, on: day1))

        let reloaded = PlaytimeSessionController(store: store, referenceDate: day1)
        XCTAssertEqual(reloaded.snapshot.todaySeconds, 300)
        XCTAssertEqual(reloaded.snapshot.sessionCount, 1)

        let unsupported = PlaytimeSessionSnapshot(schemaVersion: 42, todaySeconds: 10)
        defaults.set(try JSONEncoder().encode(unsupported), forKey: key)
        let unsupportedController = PlaytimeSessionController(store: store, referenceDate: day1)
        XCTAssertEqual(unsupportedController.lastError, .unsupportedSchemaVersion(42))

        defaults.set(Data("broken".utf8), forKey: key)
        let brokenController = PlaytimeSessionController(store: store, referenceDate: day1)
        XCTAssertEqual(brokenController.lastError, .corruptedData)

        brokenController.reset(referenceDate: day1)
        XCTAssertNil(brokenController.lastError)
        XCTAssertEqual(brokenController.snapshot.todaySeconds, 0)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingPlaytimeSessionStore: PlaytimeSessionStore {
            var stored: PlaytimeSessionSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> PlaytimeSessionSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: PlaytimeSessionSnapshot) throws {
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

        let day1 = Date(timeIntervalSince1970: 1_700_000_000)

        let corruptedStore = FailingPlaytimeSessionStore()
        corruptedStore.loadError = PlaytimeSessionError.corruptedData
        let corruptedController = PlaytimeSessionController(
            store: corruptedStore,
            dailyLimitSeconds: 600,
            referenceDate: day1
        )

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.recordDuration(seconds: 120, on: day1))
        corruptedController.startSession(at: day1)
        XCTAssertNil(corruptedController.endSession(at: day1.addingTimeInterval(60)))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot.todaySeconds, 0)
        XCTAssertEqual(corruptedController.snapshot.sessionCount, 0)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset(referenceDate: day1)
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.recordDuration(seconds: 120, on: day1))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingPlaytimeSessionStore()
        let saveFailController = PlaytimeSessionController(
            store: saveFailStore,
            dailyLimitSeconds: 600,
            referenceDate: day1
        )
        XCTAssertTrue(saveFailController.recordDuration(seconds: 180, on: day1))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "PlaytimeSessionTrackerTests", code: 1)
        XCTAssertFalse(saveFailController.recordDuration(seconds: 60, on: day1))
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryCardTextFormatting() {
        let active = PlaytimeSummaryCardView(
            snapshot: PlaytimeSessionSnapshot(todaySeconds: 600, lifetimeSeconds: 1200, sessionCount: 2, dailyLimitSeconds: 1800)
        )
        XCTAssertEqual(active.todayMinutesText, "10m")
        XCTAssertEqual(active.statusText, "20m left")

        let limitReached = PlaytimeSummaryCardView(
            snapshot: PlaytimeSessionSnapshot(todaySeconds: 1800, lifetimeSeconds: 1800, sessionCount: 3, dailyLimitSeconds: 1800)
        )
        XCTAssertEqual(limitReached.statusText, "Break time")
    }
    #endif
}
