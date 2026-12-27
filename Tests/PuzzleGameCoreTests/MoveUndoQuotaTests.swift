import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveUndoQuotaTests: XCTestCase {
    func testConsumeRefillAndBonusCharges() {
        var snapshot = MoveUndoQuotaSnapshot(maxCharges: 2)
        XCTAssertTrue(snapshot.isFull)
        XCTAssertTrue(snapshot.consumeUndo())
        XCTAssertTrue(snapshot.consumeUndo())
        XCTAssertFalse(snapshot.consumeUndo())
        XCTAssertEqual(snapshot.remainingCharges, 0)
        XCTAssertEqual(snapshot.totalUndosUsed, 2)

        snapshot.grantBonusCharges(1)
        XCTAssertEqual(snapshot.remainingCharges, 1)

        snapshot.refillForNewGame()
        XCTAssertEqual(snapshot.remainingCharges, 2)
        XCTAssertTrue(snapshot.isFull)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "MoveUndoQuotaTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.undo_quota.v1"
        let store = UserDefaultsMoveUndoQuotaStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let snapshot = MoveUndoQuotaSnapshot(remainingCharges: 1, maxCharges: 3, totalUndosUsed: 2)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("oops".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? MoveUndoQuotaError, .corruptedData)
        }

        let future = MoveUndoQuotaSnapshot(schemaVersion: 7, maxCharges: 3)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? MoveUndoQuotaError, .unsupportedSchemaVersion(7))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerExhaustionAndRecovery() {
        let store = InMemoryMoveUndoQuotaStore()
        let controller = MoveUndoQuotaController(store: store, maxCharges: 1)

        XCTAssertTrue(controller.consumeUndo())
        XCTAssertFalse(controller.consumeUndo())
        XCTAssertEqual(controller.lastError, .exhausted)

        controller.grantBonusCharges(1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.remainingCharges, 1)

        controller.refillForNewGame()
        XCTAssertEqual(controller.snapshot.remainingCharges, 1)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingMoveUndoQuotaStore: MoveUndoQuotaStore {
            var stored: MoveUndoQuotaSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> MoveUndoQuotaSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: MoveUndoQuotaSnapshot) throws {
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

        let corruptedStore = FailingMoveUndoQuotaStore()
        corruptedStore.loadError = MoveUndoQuotaError.corruptedData
        let corruptedController = MoveUndoQuotaController(store: corruptedStore, maxCharges: 2)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.consumeUndo())
        corruptedController.refillForNewGame()
        corruptedController.grantBonusCharges(2)
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot.remainingCharges, 2)
        XCTAssertEqual(corruptedController.snapshot.totalUndosUsed, 0)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.consumeUndo())
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingMoveUndoQuotaStore()
        let saveFailController = MoveUndoQuotaController(store: saveFailStore, maxCharges: 2)
        XCTAssertTrue(saveFailController.consumeUndo())
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "MoveUndoQuotaTests", code: 1)
        XCTAssertFalse(saveFailController.consumeUndo())
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)

        saveFailController.clearError()
        saveFailController.refillForNewGame()
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)

        saveFailController.clearError()
        saveFailController.grantBonusCharges(1)
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpRefillAndBonusChargesSkipSaveAndPreserveLastError() {
        final class CountingMoveUndoQuotaStore: MoveUndoQuotaStore {
            var stored: MoveUndoQuotaSnapshot?
            var saveCalls = 0

            func load() throws -> MoveUndoQuotaSnapshot? {
                stored
            }

            func save(_ snapshot: MoveUndoQuotaSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = CountingMoveUndoQuotaStore()
        let controller = MoveUndoQuotaController(store: store, maxCharges: 1)
        XCTAssertTrue(controller.consumeUndo())
        XCTAssertFalse(controller.consumeUndo())
        XCTAssertEqual(controller.lastError, .exhausted)
        let savesWhileExhausted = store.saveCalls

        controller.grantBonusCharges(0)
        XCTAssertEqual(controller.lastError, .exhausted)
        XCTAssertEqual(store.saveCalls, savesWhileExhausted)

        controller.grantBonusCharges(-2)
        XCTAssertEqual(controller.lastError, .exhausted)
        XCTAssertEqual(store.saveCalls, savesWhileExhausted)

        controller.grantBonusCharges(1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.remainingCharges, 1)
        let savesWhileFull = store.saveCalls
        XCTAssertEqual(savesWhileFull, savesWhileExhausted + 1)

        controller.refillForNewGame()
        XCTAssertEqual(store.saveCalls, savesWhileFull)

        controller.grantBonusCharges(2)
        XCTAssertEqual(store.saveCalls, savesWhileFull)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveUndoQuotaBadgeViewText() {
        let snapshot = MoveUndoQuotaSnapshot(remainingCharges: 2, maxCharges: 3)
        let badge = MoveUndoQuotaBadgeView(snapshot: snapshot)
        XCTAssertEqual(badge.quotaText, "2/3")
        XCTAssertEqual(badge.accessibilityLabel, "2 of 3 undo charges remaining")
    }
    #endif
}
