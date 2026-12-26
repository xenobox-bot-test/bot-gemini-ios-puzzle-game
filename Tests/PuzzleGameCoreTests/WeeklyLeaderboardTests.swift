import Foundation
import XCTest
@testable import PuzzleGameCore

final class WeeklyLeaderboardTests: XCTestCase {
    private func utcDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testSortingTrimmingAndRankCalculation() {
        let now = utcDate(2026, 12, 22)
        var snapshot = WeeklyLeaderboardSnapshot(maxEntries: 3, referenceDate: now)

        XCTAssertEqual(snapshot.recordEntry(score: 1_000, highestTile: 128, boardSize: .fourByFour, at: now), 1)
        XCTAssertEqual(snapshot.recordEntry(score: 3_000, highestTile: 512, boardSize: .fourByFour, at: now), 1)
        XCTAssertEqual(snapshot.recordEntry(score: 2_000, highestTile: 256, boardSize: .fiveByFive, at: now), 2)
        XCTAssertNil(snapshot.recordEntry(score: 500, highestTile: 64, boardSize: .fourByFour, at: now))

        XCTAssertEqual(snapshot.entries.count, 3)
        XCTAssertEqual(snapshot.personalBestScore, 3_000)
        XCTAssertEqual(snapshot.entries.map(\.score), [3_000, 2_000, 1_000])
    }

    func testWeekRolloverClearsOldEntries() {
        let week1 = utcDate(2026, 12, 22)
        let week2 = utcDate(2026, 12, 29)
        var snapshot = WeeklyLeaderboardSnapshot(referenceDate: week1)
        _ = snapshot.recordEntry(score: 5_000, highestTile: 512, boardSize: .fourByFour, at: week1)
        XCTAssertEqual(snapshot.entries.count, 1)

        XCTAssertTrue(snapshot.rolloverIfNeeded(to: week2))
        XCTAssertTrue(snapshot.isEmpty)
        XCTAssertNotEqual(snapshot.weekIdentifier, WeeklyLeaderboardSnapshot.utcWeekIdentifier(for: week1))
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "WeeklyLeaderboardTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.weekly_leaderboard.v1"
        let store = UserDefaultsWeeklyLeaderboardStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let date = utcDate(2026, 12, 22)
        var snapshot = WeeklyLeaderboardSnapshot(referenceDate: date)
        _ = snapshot.recordEntry(score: 12_000, highestTile: 1024, boardSize: .fourByFour, at: date)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("invalid".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? WeeklyLeaderboardStoreError, .corruptedData)
        }

        let future = WeeklyLeaderboardSnapshot(schemaVersion: 4, referenceDate: date)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? WeeklyLeaderboardStoreError, .unsupportedSchemaVersion(4))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewAccessibilitySummaryAndMedalMapping() {
        let date = utcDate(2026, 12, 22)
        var snapshot = WeeklyLeaderboardSnapshot(referenceDate: date)
        let emptyCard = WeeklyLeaderboardCardView(snapshot: snapshot)
        XCTAssertTrue(emptyCard.accessibilitySummary.contains("no scores recorded yet"))

        _ = snapshot.recordEntry(score: 8_000, highestTile: 1024, boardSize: .fourByFour, at: date)
        let populatedCard = WeeklyLeaderboardCardView(snapshot: snapshot)
        XCTAssertTrue(populatedCard.accessibilitySummary.contains("best score 8000"))
        XCTAssertEqual(populatedCard.medalSymbol(for: 1), "medal.fill")
        XCTAssertEqual(populatedCard.medalSymbol(for: 4), "number.circle")
    }
    #endif

    func testRolloverIgnoresEarlierWeekClockSkew() {
        let week2 = Date(timeIntervalSince1970: 1_700_000_000 + 86_400 * 7)
        let week1 = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = WeeklyLeaderboardSnapshot(referenceDate: week2)
        _ = snapshot.recordEntry(score: 500, highestTile: 128, boardSize: .fourByFour, at: week2)
        XCTAssertFalse(snapshot.rolloverIfNeeded(to: week1))
        XCTAssertEqual(snapshot.entries.count, 1)
        XCTAssertEqual(snapshot.personalBestScore, 500)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingWeeklyLeaderboardStore: WeeklyLeaderboardStore {
            var stored: WeeklyLeaderboardSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> WeeklyLeaderboardSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: WeeklyLeaderboardSnapshot) throws {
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

        let date = utcDate(2026, 12, 22)

        let corruptedStore = FailingWeeklyLeaderboardStore()
        corruptedStore.loadError = WeeklyLeaderboardStoreError.corruptedData
        let corruptedController = WeeklyLeaderboardController(store: corruptedStore, referenceDate: date)

        XCTAssertEqual(corruptedController.lastStoreError, .corruptedData)
        XCTAssertNil(corruptedController.recordGame(score: 1_500, highestTile: 256, boardSize: .fourByFour, at: date))
        corruptedController.clearWeek()
        XCTAssertEqual(corruptedController.lastStoreError, .corruptedData)
        XCTAssertTrue(corruptedController.snapshot.isEmpty)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.resetAll(referenceDate: date)
        XCTAssertNil(corruptedController.lastStoreError)
        XCTAssertEqual(corruptedController.recordGame(score: 1_500, highestTile: 256, boardSize: .fourByFour, at: date), 1)
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingWeeklyLeaderboardStore()
        let saveFailController = WeeklyLeaderboardController(store: saveFailStore, referenceDate: date)
        XCTAssertEqual(saveFailController.recordGame(score: 1_000, highestTile: 128, boardSize: .fourByFour, at: date), 1)
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "WeeklyLeaderboardTests", code: 1)
        XCTAssertNil(saveFailController.recordGame(score: 2_000, highestTile: 512, boardSize: .fourByFour, at: date))
        XCTAssertEqual(saveFailController.lastStoreError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }
}
