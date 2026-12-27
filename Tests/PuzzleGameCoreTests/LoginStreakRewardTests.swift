import Foundation
import XCTest
@testable import PuzzleGameCore

final class LoginStreakRewardTests: XCTestCase {
    func testConsecutiveDaysDuplicateClaimAndReset() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let day2 = day1.addingTimeInterval(86_400)
        let day3 = day2.addingTimeInterval(86_400)
        let day6 = day3.addingTimeInterval(86_400 * 3)

        var snapshot = LoginStreakRewardSnapshot()

        let first = snapshot.claim(on: day1)
        XCTAssertEqual(first?.dayNumber, 1)
        XCTAssertEqual(first?.coinAmount, 25)
        XCTAssertEqual(snapshot.currentStreak, 1)

        XCTAssertNil(snapshot.claim(on: day1))
        XCTAssertFalse(snapshot.canClaim(on: day1))

        let second = snapshot.claim(on: day2)
        XCTAssertEqual(second?.dayNumber, 2)
        XCTAssertEqual(snapshot.currentStreak, 2)

        let third = snapshot.claim(on: day3)
        XCTAssertEqual(third?.dayNumber, 3)
        XCTAssertEqual(third?.bonusHintCount, 1)
        XCTAssertEqual(snapshot.bestStreak, 3)

        let resetClaim = snapshot.claim(on: day6)
        XCTAssertEqual(resetClaim?.dayNumber, 1)
        XCTAssertEqual(snapshot.currentStreak, 1)
        XCTAssertEqual(snapshot.bestStreak, 3)
        XCTAssertEqual(snapshot.totalClaims, 4)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "LoginStreakRewardTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.login_streak.v1"
        let store = UserDefaultsLoginStreakRewardStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = LoginStreakRewardSnapshot()
        _ = snapshot.claim(on: day1)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("bad".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? LoginStreakRewardError, .corruptedData)
        }

        let future = LoginStreakRewardSnapshot(schemaVersion: 6)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? LoginStreakRewardError, .unsupportedSchemaVersion(6))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerDuplicateErrorAndRecovery() {
        let store = InMemoryLoginStreakRewardStore()
        let controller = LoginStreakRewardController(store: store)
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)

        let first = controller.claimDailyReward(on: day1)
        XCTAssertNotNil(first)
        XCTAssertNil(controller.lastError)

        XCTAssertNil(controller.claimDailyReward(on: day1))
        XCTAssertEqual(controller.lastError, .alreadyClaimedToday)

        controller.reset()
        XCTAssertEqual(controller.snapshot.currentStreak, 0)
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingLoginStreakRewardStore: LoginStreakRewardStore {
            var stored: LoginStreakRewardSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> LoginStreakRewardSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: LoginStreakRewardSnapshot) throws {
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
        let day2 = day1.addingTimeInterval(86_400)

        let corruptedStore = FailingLoginStreakRewardStore()
        corruptedStore.loadError = LoginStreakRewardError.corruptedData
        let corruptedController = LoginStreakRewardController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertNil(corruptedController.claimDailyReward(on: day1))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot.currentStreak, 0)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertNotNil(corruptedController.claimDailyReward(on: day1))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingLoginStreakRewardStore()
        let saveFailController = LoginStreakRewardController(store: saveFailStore)
        let claimed = saveFailController.claimDailyReward(on: day1)
        XCTAssertNotNil(claimed)
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "LoginStreakRewardTests", code: 1)
        XCTAssertNil(saveFailController.claimDailyReward(on: day2))
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testLoginStreakCardViewRewardText() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let snapshot = LoginStreakRewardSnapshot(
            currentStreak: 2,
            bestStreak: 2,
            lastClaimDayKey: LoginStreakCalendar.dayKey(for: day1),
            totalClaims: 2
        )
        let nextDay = day1.addingTimeInterval(86_400)
        let card = LoginStreakCardView(snapshot: snapshot, referenceDate: nextDay)
        XCTAssertTrue(card.isClaimable)
        XCTAssertEqual(card.nextTier.dayNumber, 3)
        XCTAssertEqual(card.rewardText, "+60 coins · +1 hint")
    }
    #endif
}
