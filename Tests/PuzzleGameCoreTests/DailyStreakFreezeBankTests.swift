import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyStreakFreezeBankTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.daily.streak.freeze.bank.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testEarnConsumeCapacityAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_streak_freeze_bank.v1"
        let store = UserDefaultsDailyStreakFreezeBankStore(userDefaults: defaults, key: key)
        let controller = DailyStreakFreezeBankController(store: store)

        XCTAssertEqual(controller.snapshot.availableTokens, 1)
        XCTAssertEqual(controller.snapshot.maxCapacity, 3)
        XCTAssertTrue(controller.addTokens(id: "e1", amount: 2, kind: .earned, dayKey: "2026-12-27"))
        XCTAssertTrue(controller.snapshot.isFull)
        XCTAssertFalse(controller.addTokens(id: "e2", amount: 1, kind: .granted, dayKey: "2026-12-27"))
        XCTAssertEqual(controller.lastError, .capacityExceeded)

        XCTAssertTrue(controller.consumeToken(id: "c1", dayKey: "2026-12-28"))
        XCTAssertEqual(controller.snapshot.availableTokens, 2)
        XCTAssertEqual(controller.snapshot.totalConsumed, 1)

        let reloaded = DailyStreakFreezeBankController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.setMaxCapacity(1))
        XCTAssertEqual(reloaded.snapshot.availableTokens, 1)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, DailyStreakFreezeBankSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationDuplicateIDAndNoOpSaveGuards() {
        let store = CountingDailyStreakFreezeBankStore()
        let controller = DailyStreakFreezeBankController(store: store)

        XCTAssertTrue(controller.setMaxCapacity(3))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.addTokens(id: "   ", dayKey: "2026-12-27"))
        XCTAssertEqual(controller.lastError, .invalidEventID)
        XCTAssertFalse(controller.addTokens(id: "e1", amount: 0, dayKey: "2026-12-27"))
        XCTAssertEqual(controller.lastError, .invalidAmount)
        XCTAssertFalse(controller.addTokens(id: "e1", dayKey: "2026-13-40"))
        XCTAssertEqual(controller.lastError, .invalidDayKey)
        XCTAssertFalse(controller.setMaxCapacity(99))
        XCTAssertEqual(controller.lastError, .invalidCapacity)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.addTokens(id: "e1", dayKey: "2026-12-27"))
        XCTAssertFalse(controller.addTokens(id: " e1 ", dayKey: "2026-12-27"))
        XCTAssertEqual(controller.lastError, .duplicateEventID)
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testInvalidCalendarDayKeysRejectedIncludingPersistence() {
        XCTAssertTrue(DailyStreakFreezeBankBounds.isValidDayKey("2024-02-29"))
        XCTAssertTrue(DailyStreakFreezeBankBounds.isValidDayKey("2026-12-27"))
        XCTAssertFalse(DailyStreakFreezeBankBounds.isValidDayKey("2025-02-29"))
        XCTAssertFalse(DailyStreakFreezeBankBounds.isValidDayKey("2026-02-31"))
        XCTAssertFalse(DailyStreakFreezeBankBounds.isValidDayKey("2026-04-31"))

        let store = CountingDailyStreakFreezeBankStore()
        let controller = DailyStreakFreezeBankController(store: store)
        XCTAssertFalse(controller.addTokens(id: "e1", dayKey: "2026-02-31"))
        XCTAssertEqual(controller.lastError, .invalidDayKey)
        XCTAssertEqual(store.saveCallCount, 0)

        let defaults = makeIsolatedDefaults()
        let key = "test.daily_streak_freeze_bank.invalid_calendar_date.v1"
        let udStore = UserDefaultsDailyStreakFreezeBankStore(userDefaults: defaults, key: key)
        let badSnapshot = DailyStreakFreezeBankSnapshot(
            availableTokens: 1,
            maxCapacity: 3,
            totalConsumed: 0,
            history: [DailyStreakFreezeEvent(id: "bad1", kind: .earned, delta: 1, dayKey: "2026-02-31")]
        )
        defaults.set(try! JSONEncoder().encode(badSnapshot), forKey: key)
        XCTAssertThrowsError(try udStore.load()) { error in
            XCTAssertEqual(error as? DailyStreakFreezeBankError, .corruptedData)
        }
    }

    func testInsufficientTokensAndOverflowGuards() {
        let store = CountingDailyStreakFreezeBankStore()
        store.snapshot = DailyStreakFreezeBankSnapshot(availableTokens: 0, maxCapacity: 3, totalConsumed: 0)
        let emptyController = DailyStreakFreezeBankController(store: store)
        XCTAssertFalse(emptyController.consumeToken(id: "c1", dayKey: "2026-12-27"))
        XCTAssertEqual(emptyController.lastError, .insufficientTokens)

        let overflowStore = CountingDailyStreakFreezeBankStore()
        overflowStore.snapshot = DailyStreakFreezeBankSnapshot(availableTokens: 1, maxCapacity: 3, totalConsumed: Int.max)
        let overflowController = DailyStreakFreezeBankController(store: overflowStore)
        XCTAssertFalse(overflowController.consumeToken(id: "c2", dayKey: "2026-12-27"))
        XCTAssertEqual(overflowController.lastError, .counterOverflow)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.daily_streak_freeze_bank.corrupted.v1"
        let store = UserDefaultsDailyStreakFreezeBankStore(userDefaults: defaults, key: key)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyStreakFreezeBankError, .corruptedData)
        }

        let overCap = DailyStreakFreezeBankSnapshot(availableTokens: 5, maxCapacity: 3)
        defaults.set(try! JSONEncoder().encode(overCap), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyStreakFreezeBankError, .corruptedData)
        }

        let counting = CountingDailyStreakFreezeBankStore()
        counting.shouldFailLoad = true
        let controller = DailyStreakFreezeBankController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.addTokens(id: "e1", dayKey: "2026-12-27"))
        XCTAssertFalse(controller.consumeToken(id: "c1", dayKey: "2026-12-27"))
        XCTAssertFalse(controller.setMaxCapacity(4))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.addTokens(id: "e2", dayKey: "2026-12-27"))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingDailyStreakFreezeBankStore: DailyStreakFreezeBankStore {
    var snapshot: DailyStreakFreezeBankSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> DailyStreakFreezeBankSnapshot? {
        if shouldFailLoad {
            throw DailyStreakFreezeBankError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: DailyStreakFreezeBankSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw DailyStreakFreezeBankError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
