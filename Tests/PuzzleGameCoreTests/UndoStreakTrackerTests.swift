import XCTest
@testable import PuzzleGameCore

final class UndoStreakTrackerTests: XCTestCase {
    func testRecordCleanMovesAndUndoUpdateCurrentBestAndTotals() {
        let controller = UndoStreakController(store: InMemoryUndoStreakStore())
        XCTAssertEqual(controller.snapshot, UndoStreakSnapshot())
        XCTAssertFalse(controller.snapshot.isHotStreak)

        XCTAssertTrue(controller.recordCleanMove(count: 6))
        XCTAssertEqual(controller.snapshot.currentNoUndoMoves, 6)
        XCTAssertEqual(controller.snapshot.bestNoUndoMoves, 6)
        XCTAssertFalse(controller.snapshot.isHotStreak)

        XCTAssertTrue(controller.recordCleanMove(count: 4))
        XCTAssertEqual(controller.snapshot.currentNoUndoMoves, 10)
        XCTAssertEqual(controller.snapshot.bestNoUndoMoves, 10)
        XCTAssertTrue(controller.snapshot.isHotStreak)

        XCTAssertTrue(controller.recordUndoUsed())
        XCTAssertEqual(controller.snapshot.currentNoUndoMoves, 0)
        XCTAssertEqual(controller.snapshot.bestNoUndoMoves, 10)
        XCTAssertEqual(controller.snapshot.totalUndosUsed, 1)
        XCTAssertFalse(controller.snapshot.isHotStreak)
        XCTAssertNil(controller.lastError)
    }

    func testInvalidMoveCountSetsErrorWithoutMutatingSnapshot() {
        let controller = UndoStreakController(store: InMemoryUndoStreakStore())
        XCTAssertTrue(controller.recordCleanMove(count: 3))
        XCTAssertFalse(controller.recordCleanMove(count: 0))
        XCTAssertEqual(controller.lastError, .invalidMoveCount)
        XCTAssertEqual(controller.snapshot.currentNoUndoMoves, 3)
        XCTAssertEqual(
            UndoStreakError.invalidMoveCount.userFacingMessage,
            "Move count must be greater than zero."
        )
    }

    func testUserDefaultsPersistenceAndReset() {
        let suiteName = "UndoStreakTrackerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.undo_streak"
        let store = UserDefaultsUndoStreakStore(userDefaults: defaults, key: key)
        let first = UndoStreakController(store: store)
        XCTAssertTrue(first.recordCleanMove(count: 12))
        XCTAssertTrue(first.recordUndoUsed())

        let reloaded = UndoStreakController(store: store)
        XCTAssertEqual(reloaded.snapshot.currentNoUndoMoves, 0)
        XCTAssertEqual(reloaded.snapshot.bestNoUndoMoves, 12)
        XCTAssertEqual(reloaded.snapshot.totalUndosUsed, 1)
        XCTAssertNil(reloaded.lastError)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, UndoStreakSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedUserDefaultsDataSetsCorruptedDataError() {
        let suiteName = "UndoStreakTrackerTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.undo_streak.corrupt"
        defaults.set(Data("bad-json".utf8), forKey: key)

        let store = UserDefaultsUndoStreakStore(userDefaults: defaults, key: key)
        let controller = UndoStreakController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, UndoStreakSnapshot())

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingUndoStreakStore: UndoStreakStore {
            var stored = UndoStreakSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> UndoStreakSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: UndoStreakSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = UndoStreakSnapshot()
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingUndoStreakStore()
        corruptedStore.loadError = UndoStreakError.corruptedData
        let corruptedController = UndoStreakController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.recordCleanMove(count: 3))
        XCTAssertFalse(corruptedController.recordUndoUsed())
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, UndoStreakSnapshot())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.recordCleanMove(count: 3))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingUndoStreakStore()
        let saveFailController = UndoStreakController(store: saveFailStore)
        XCTAssertTrue(saveFailController.recordCleanMove(count: 5))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = UndoStreakError.saveFailed
        XCTAssertFalse(saveFailController.recordUndoUsed())
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStateAndAccessibilitySummary() {
        let building = UndoStreakCardView(
            snapshot: UndoStreakSnapshot(currentNoUndoMoves: 4, bestNoUndoMoves: 9, totalUndosUsed: 2)
        )
        XCTAssertEqual(building.visualState, .building)
        XCTAssertEqual(building.accessibilitySummary, "Undo-free streak 4 moves, best 9")

        let hot = UndoStreakCardView(
            snapshot: UndoStreakSnapshot(currentNoUndoMoves: 12, bestNoUndoMoves: 12, totalUndosUsed: 0)
        )
        XCTAssertEqual(hot.visualState, .hotStreak)
        XCTAssertEqual(hot.accessibilitySummary, "Hot undo-free streak 12 moves, best 12")
    }
    #endif
}
