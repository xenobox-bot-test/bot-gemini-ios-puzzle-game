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
