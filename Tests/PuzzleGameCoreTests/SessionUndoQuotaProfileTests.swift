import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionUndoQuotaProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.session.undo.quota.profile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testModesConsumptionBonusAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_undo_quota_profile.v1"
        let store = UserDefaultsSessionUndoQuotaProfileStore(userDefaults: defaults, key: key)
        let controller = SessionUndoQuotaProfileController(store: store)

        XCTAssertEqual(controller.snapshot.mode, .classic3)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Classic (3) · 3/3 left")
        XCTAssertTrue(controller.consumeUndo())
        XCTAssertTrue(controller.consumeUndo())
        XCTAssertTrue(controller.consumeUndo())
        XCTAssertFalse(controller.consumeUndo())
        XCTAssertEqual(controller.lastError, .quotaExhausted)

        XCTAssertTrue(controller.grantBonusUndos(2))
        XCTAssertEqual(controller.snapshot.remainingCount, 2)
        XCTAssertEqual(controller.snapshot.totalAllowance, 5)
        XCTAssertNil(controller.lastError)

        let reloaded = SessionUndoQuotaProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        XCTAssertTrue(reloaded.selectMode(.unlimited))
        XCTAssertNil(reloaded.snapshot.remainingCount)
        XCTAssertTrue(reloaded.consumeUndo())
        XCTAssertEqual(reloaded.snapshot.summaryLabel, "Unlimited · 1 used")

        XCTAssertTrue(reloaded.selectMode(.challenge0))
        XCTAssertFalse(reloaded.consumeUndo())
        XCTAssertEqual(reloaded.lastError, .quotaExhausted)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, SessionUndoQuotaProfileSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationOverflowAndNoOpSaveGuards() {
        let store = CountingSessionUndoQuotaProfileStore()
        let controller = SessionUndoQuotaProfileController(store: store)

        XCTAssertTrue(controller.selectMode(.classic3))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.grantBonusUndos(0))
        XCTAssertEqual(controller.lastError, .invalidBonusAmount)
        XCTAssertFalse(controller.grantBonusUndos(-2))
        XCTAssertEqual(controller.lastError, .invalidBonusAmount)
        XCTAssertFalse(controller.grantBonusUndos(25))
        XCTAssertEqual(controller.lastError, .bonusLimitExceeded)
        XCTAssertEqual(store.saveCallCount, 0)

        let overflowStore = CountingSessionUndoQuotaProfileStore()
        overflowStore.snapshot = SessionUndoQuotaProfileSnapshot(mode: .unlimited, usedCount: Int.max)
        let overflowController = SessionUndoQuotaProfileController(store: overflowStore)
        XCTAssertFalse(overflowController.consumeUndo())
        XCTAssertEqual(overflowController.lastError, .counterOverflow)

        store.shouldFailSave = true
        XCTAssertFalse(controller.consumeUndo())
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.usedCount, 0)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_undo_quota_profile.corrupted.v1"
        let store = UserDefaultsSessionUndoQuotaProfileStore(userDefaults: defaults, key: key)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SessionUndoQuotaProfileError, .corruptedData)
        }

        let overUsed = SessionUndoQuotaProfileSnapshot(mode: .strict1, usedCount: 5, bonusGranted: 0)
        defaults.set(try! JSONEncoder().encode(overUsed), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? SessionUndoQuotaProfileError, .corruptedData)
        }

        let counting = CountingSessionUndoQuotaProfileStore()
        counting.shouldFailLoad = true
        let controller = SessionUndoQuotaProfileController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectMode(.unlimited))
        XCTAssertFalse(controller.consumeUndo())
        XCTAssertFalse(controller.grantBonusUndos(1))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.consumeUndo())
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingSessionUndoQuotaProfileStore: SessionUndoQuotaProfileStore {
    var snapshot: SessionUndoQuotaProfileSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> SessionUndoQuotaProfileSnapshot? {
        if shouldFailLoad {
            throw SessionUndoQuotaProfileError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: SessionUndoQuotaProfileSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw SessionUndoQuotaProfileError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
