import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileMilestoneTests: XCTestCase {
    func testTrackerUnlocksMultipleMilestonesAndPreservesFirstReachDate() {
        let initialDate = Date(timeIntervalSince1970: 1_700_000_000)
        let laterDate = Date(timeIntervalSince1970: 1_700_005_000)
        var tracker = TileMilestoneTracker()

        let board1024 = GameBoard(cells: [
            [1024, 256, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 9_000)

        let firstUnlocked = tracker.evaluate(board: board1024, boardSize: .fourByFour, now: initialDate)
        XCTAssertEqual(firstUnlocked, [.tile256, .tile512, .tile1024])
        XCTAssertEqual(tracker.snapshot.highestReachedMilestone, .tile1024)
        XCTAssertEqual(tracker.snapshot.nextUnreachedMilestone, .tile2048)

        let improvedBoard = GameBoard(cells: [
            [1024, 512, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 12_500)

        let secondUnlocked = tracker.evaluate(board: improvedBoard, boardSize: .fiveByFive, now: laterDate)
        XCTAssertTrue(secondUnlocked.isEmpty)
        XCTAssertEqual(tracker.snapshot.records[.tile1024]?.reachedAt, initialDate)
        XCTAssertEqual(tracker.snapshot.records[.tile1024]?.bestScoreAtReach, 12_500)
        XCTAssertEqual(tracker.snapshot.records[.tile1024]?.boardSize, .fourByFour)
    }

    func testSubThresholdAndFullMilestoneProgress() {
        var snapshot = TileMilestoneSnapshot()
        let lowUnlock = snapshot.recordIfReached(highestTile: 128, score: 500, boardSize: .fourByFour)
        XCTAssertTrue(lowUnlock.isEmpty)
        XCTAssertEqual(snapshot.reachedCount, 0)
        XCTAssertEqual(snapshot.nextUnreachedMilestone, .tile256)
        XCTAssertEqual(snapshot.progressRatio, 0.0, accuracy: 0.0001)

        let allUnlock = snapshot.recordIfReached(highestTile: 8192, score: 95_000, boardSize: .fourByFour)
        XCTAssertEqual(allUnlock, TileMilestoneID.allCases)
        XCTAssertTrue(snapshot.isAllReached)
        XCTAssertNil(snapshot.nextUnreachedMilestone)
        XCTAssertEqual(snapshot.highestReachedMilestone, .tile8192)
        XCTAssertEqual(snapshot.progressRatio, 1.0, accuracy: 0.0001)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "TileMilestoneTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "milestones_test_key"
        let store = UserDefaultsTileMilestoneStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let reachedAt = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = TileMilestoneSnapshot()
        snapshot.recordIfReached(highestTile: 2048, score: 20_480, boardSize: .fourByFour, at: reachedAt)
        try store.save(snapshot)

        let loaded = try store.load()
        XCTAssertEqual(loaded, snapshot)
        XCTAssertEqual(loaded?.records[.tile2048]?.reachedAt, reachedAt)

        defaults.set(Data("not json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? TileMilestoneStoreError, .corruptedData)
        }

        let futureSnapshot = TileMilestoneSnapshot(schemaVersion: 99)
        try store.save(futureSnapshot)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? TileMilestoneStoreError, .unsupportedSchemaVersion(99))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testInMemoryStoreRoundTripAndClear() throws {
        let store = InMemoryTileMilestoneStore()
        XCTAssertNil(try store.load())

        var snapshot = TileMilestoneSnapshot()
        snapshot.recordIfReached(highestTile: 512, score: 4_200, boardSize: .fiveByFive)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        store.clear()
        XCTAssertNil(try store.load())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewStatesAndAccessibility() {
        let emptyView = TileMilestoneSummaryView(snapshot: TileMilestoneSnapshot())
        XCTAssertEqual(emptyView.headerText, "0/6 Reached")
        XCTAssertEqual(emptyView.completionBadgeText, "0%")
        XCTAssertEqual(emptyView.cardBorderWidth, 1)
        XCTAssertEqual(emptyView.accessibilitySummary, "Tile milestones, 0 of 6 reached")
        XCTAssertEqual(emptyView.rowAccessibilityHint(for: .tile256), "Merge tiles to reach 256")

        var completeSnapshot = TileMilestoneSnapshot()
        completeSnapshot.recordIfReached(highestTile: 8192, score: 90_000, boardSize: .fourByFour)
        let completeView = TileMilestoneSummaryView(snapshot: completeSnapshot)
        XCTAssertEqual(completeView.headerText, "6/6 Reached")
        XCTAssertEqual(completeView.completionBadgeText, "Complete")
        XCTAssertEqual(completeView.cardBorderWidth, 1.5)
        XCTAssertEqual(completeView.accessibilitySummary, "Tile milestones, all 6 reached")
        XCTAssertEqual(completeView.rowAccessibilityHint(for: .tile2048), "Milestone completed")
        XCTAssertTrue(completeView.rowAccessibilityLabel(for: .tile2048).contains("90000"))
    }
    #endif

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingTileMilestoneStore: TileMilestoneStore {
            var stored: TileMilestoneSnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> TileMilestoneSnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: TileMilestoneSnapshot) throws {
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

        let board = GameBoard(cells: [
            [512, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let corruptedStore = FailingTileMilestoneStore()
        corruptedStore.loadError = TileMilestoneStoreError.corruptedData
        let corruptedController = TileMilestoneController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastStoreError, .corruptedData)
        XCTAssertTrue(corruptedController.evaluate(board: board, boardSize: .fourByFour, now: now).isEmpty)
        XCTAssertEqual(corruptedController.lastStoreError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, TileMilestoneSnapshot())
        XCTAssertNil(corruptedController.latestUnlockNotice)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.resetAll()
        XCTAssertNil(corruptedController.lastStoreError)
        XCTAssertFalse(corruptedController.evaluate(board: board, boardSize: .fourByFour, now: now).isEmpty)
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingTileMilestoneStore()
        saveFailStore.saveError = NSError(domain: "TileMilestoneTests", code: 1)
        let saveFailController = TileMilestoneController(store: saveFailStore)
        XCTAssertTrue(saveFailController.evaluate(board: board, boardSize: .fourByFour, now: now).isEmpty)
        XCTAssertEqual(saveFailController.lastStoreError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, TileMilestoneSnapshot())
        XCTAssertNil(saveFailController.latestUnlockNotice)
    }
}
