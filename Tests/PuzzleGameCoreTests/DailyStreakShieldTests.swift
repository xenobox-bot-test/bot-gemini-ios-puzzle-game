import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyStreakShieldTests: XCTestCase {
    func testEarnConsumeAndGuardRules() {
        let controller = DailyStreakShieldController(store: InMemoryDailyStreakShieldStore(), defaultMaxShields: 2)
        XCTAssertEqual(controller.snapshot.availableShields, 1)

        XCTAssertTrue(controller.earnShield())
        XCTAssertEqual(controller.snapshot.availableShields, 2)
        XCTAssertFalse(controller.earnShield())
        XCTAssertEqual(controller.lastError, .inventoryFull)

        XCTAssertTrue(controller.consumeShield(for: "2026-12-26"))
        XCTAssertEqual(controller.snapshot.availableShields, 1)
        XCTAssertEqual(controller.snapshot.totalShieldsUsed, 1)
        XCTAssertFalse(controller.consumeShield(for: "2026-12-26"))
        XCTAssertEqual(controller.lastError, .alreadyProtectedToday)

        XCTAssertTrue(controller.consumeShield(for: "2026-12-27"))
        XCTAssertEqual(controller.snapshot.availableShields, 0)
        XCTAssertFalse(controller.consumeShield(for: "2026-12-28"))
        XCTAssertEqual(controller.lastError, .noShieldsAvailable)
    }

    func testUserDefaultsPersistenceAndCorruptionRecovery() {
        let suiteName = "DailyStreakShieldTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.daily_streak_shield.v1"
        let first = DailyStreakShieldController(
            store: UserDefaultsDailyStreakShieldStore(userDefaults: defaults, key: key)
        )
        XCTAssertTrue(first.earnShield())
        XCTAssertTrue(first.consumeShield(for: "2026-12-26"))

        let second = DailyStreakShieldController(
            store: UserDefaultsDailyStreakShieldStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(second.snapshot.availableShields, 1)
        XCTAssertEqual(second.snapshot.lastProtectedDateKey, "2026-12-26")

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = DailyStreakShieldController(
            store: UserDefaultsDailyStreakShieldStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(broken.lastError, .corruptedData)
        XCTAssertFalse(broken.earnShield())
        XCTAssertFalse(broken.consumeShield(for: "2026-12-27"))
        XCTAssertEqual(broken.lastError, .corruptedData)
        XCTAssertEqual(broken.snapshot.availableShields, 1)
        XCTAssertEqual(defaults.data(forKey: key), Data("corrupted".utf8))

        broken.reset()
        XCTAssertNil(broken.lastError)
        XCTAssertEqual(broken.snapshot.availableShields, 1)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        let store = InMemoryDailyStreakShieldStore()
        let controller = DailyStreakShieldController(store: store, defaultMaxShields: 3)
        XCTAssertEqual(controller.snapshot.availableShields, 1)

        store.shouldThrowOnSave = true
        XCTAssertFalse(controller.earnShield())
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.availableShields, 1)

        XCTAssertFalse(controller.consumeShield(for: "2026-12-27"))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.availableShields, 1)
        XCTAssertNil(controller.snapshot.lastProtectedDateKey)
        XCTAssertEqual(controller.snapshot.totalShieldsUsed, 0)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewStatusText() {
        let card = DailyStreakShieldCardView(snapshot: DailyStreakShieldSnapshot(availableShields: 2, maxShields: 3))
        XCTAssertEqual(card.statusText, "Streak Shields: 2/3")
    }
    #endif
}
