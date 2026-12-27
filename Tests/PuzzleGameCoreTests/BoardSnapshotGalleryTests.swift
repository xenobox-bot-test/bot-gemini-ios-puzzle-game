import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardSnapshotGalleryTests: XCTestCase {
    func testRecordsReplaceLowerScoreAndKeepCapacity() {
        let store = InMemoryBoardSnapshotGalleryStore()
        let controller = BoardSnapshotGalleryController(store: store, maxCapacity: 2)
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        let first = BoardSnapshotRecord(
            dateKey: "2026-12-24",
            boardSize: 4,
            score: 1024,
            highestTile: 128,
            moveCount: 80,
            savedAt: t0
        )
        let lowerDuplicate = BoardSnapshotRecord(
            dateKey: "2026-12-24",
            boardSize: 4,
            score: 512,
            highestTile: 64,
            moveCount: 40,
            savedAt: t0.addingTimeInterval(60)
        )
        let higherDuplicate = BoardSnapshotRecord(
            dateKey: "2026-12-24",
            boardSize: 4,
            score: 2048,
            highestTile: 256,
            moveCount: 120,
            savedAt: t0.addingTimeInterval(120)
        )
        let day2 = BoardSnapshotRecord(
            dateKey: "2026-12-25",
            boardSize: 4,
            score: 1500,
            highestTile: 128,
            moveCount: 95,
            savedAt: t0.addingTimeInterval(180)
        )
        let day3 = BoardSnapshotRecord(
            dateKey: "2026-12-26",
            boardSize: 4,
            score: 3000,
            highestTile: 512,
            moveCount: 150,
            savedAt: t0.addingTimeInterval(240)
        )

        controller.record(first)
        controller.record(lowerDuplicate)
        XCTAssertEqual(controller.snapshot.records.first?.score, 1024)

        controller.record(higherDuplicate)
        XCTAssertEqual(controller.snapshot.records.first?.score, 2048)

        controller.record(day2)
        controller.record(day3)
        XCTAssertEqual(controller.snapshot.records.count, 2)
        XCTAssertEqual(controller.snapshot.records.map(\.dateKey), ["2026-12-26", "2026-12-25"])
        XCTAssertEqual(controller.snapshot.bestScore, 3000)
        XCTAssertEqual(controller.snapshot.highestTileEver, 512)
        XCTAssertNil(controller.lastError)
    }

    func testUserDefaultsPersistenceAndCorruptionRecovery() {
        let suiteName = "BoardSnapshotGalleryTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.board_snapshot_gallery.v1"
        let firstController = BoardSnapshotGalleryController(
            store: UserDefaultsBoardSnapshotGalleryStore(userDefaults: defaults, key: key)
        )
        firstController.record(
            BoardSnapshotRecord(
                dateKey: "2026-12-26",
                boardSize: 4,
                score: 4096,
                highestTile: 1024,
                moveCount: 210
            )
        )

        let secondController = BoardSnapshotGalleryController(
            store: UserDefaultsBoardSnapshotGalleryStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(secondController.snapshot.records.count, 1)
        XCTAssertEqual(secondController.snapshot.bestScore, 4096)

        defaults.set(Data("invalid-json".utf8), forKey: key)
        let brokenController = BoardSnapshotGalleryController(
            store: UserDefaultsBoardSnapshotGalleryStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        XCTAssertTrue(brokenController.snapshot.isEmpty)
        brokenController.record(
            BoardSnapshotRecord(
                dateKey: "2026-12-26",
                boardSize: 4,
                score: 512,
                highestTile: 64,
                moveCount: 30
            )
        )
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        XCTAssertTrue(brokenController.snapshot.isEmpty)
        XCTAssertEqual(defaults.data(forKey: key), Data("invalid-json".utf8))

        brokenController.reset()
        XCTAssertNil(brokenController.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        let store = InMemoryBoardSnapshotGalleryStore()
        let controller = BoardSnapshotGalleryController(store: store, maxCapacity: 4)
        controller.record(
            BoardSnapshotRecord(
                dateKey: "2026-12-25",
                boardSize: 4,
                score: 1024,
                highestTile: 128,
                moveCount: 80
            )
        )
        XCTAssertEqual(controller.snapshot.records.count, 1)

        store.shouldThrowOnSave = true
        controller.record(
            BoardSnapshotRecord(
                dateKey: "2026-12-26",
                boardSize: 4,
                score: 2048,
                highestTile: 256,
                moveCount: 120
            )
        )
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.records.count, 1)
        XCTAssertEqual(controller.snapshot.bestScore, 1024)
    }

    func testLowerScoreDuplicateRecordPreservesLastErrorAndSkipsSave() {
        final class CountingStore: BoardSnapshotGalleryStore {
            var stored: BoardSnapshotGallerySnapshot?
            var shouldThrowOnSave = false
            var saveCalls = 0

            func load() throws -> BoardSnapshotGallerySnapshot? {
                stored
            }

            func save(_ snapshot: BoardSnapshotGallerySnapshot) throws {
                saveCalls += 1
                if shouldThrowOnSave {
                    throw BoardSnapshotGalleryError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                shouldThrowOnSave = false
            }
        }

        let store = CountingStore()
        let controller = BoardSnapshotGalleryController(store: store, maxCapacity: 4)
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        let baseline = BoardSnapshotRecord(
            dateKey: "2026-12-26",
            boardSize: 4,
            score: 2048,
            highestTile: 256,
            moveCount: 120,
            savedAt: t0
        )
        controller.record(baseline)
        XCTAssertEqual(controller.snapshot.bestScore, 2048)

        store.shouldThrowOnSave = true
        let failedUpdate = BoardSnapshotRecord(
            dateKey: "2026-12-27",
            boardSize: 4,
            score: 4096,
            highestTile: 512,
            moveCount: 200,
            savedAt: t0.addingTimeInterval(60)
        )
        controller.record(failedUpdate)
        XCTAssertEqual(controller.lastError, .saveFailed)
        let savesBeforeNoOp = store.saveCalls

        store.shouldThrowOnSave = false
        let lowerDuplicate = BoardSnapshotRecord(
            dateKey: "2026-12-26",
            boardSize: 4,
            score: 1024,
            highestTile: 128,
            moveCount: 60,
            savedAt: t0.addingTimeInterval(120)
        )
        controller.record(lowerDuplicate)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)
        XCTAssertEqual(controller.snapshot.records.count, 1)
        XCTAssertEqual(controller.snapshot.bestScore, 2048)
    }

    func testDuplicateEqualRecordSkipsSaveAndPreservesLastError() {
        final class CountingStore: BoardSnapshotGalleryStore {
            var stored: BoardSnapshotGallerySnapshot?
            var shouldThrowOnSave = false
            var saveCalls = 0

            func load() throws -> BoardSnapshotGallerySnapshot? {
                stored
            }

            func save(_ snapshot: BoardSnapshotGallerySnapshot) throws {
                saveCalls += 1
                if shouldThrowOnSave {
                    throw BoardSnapshotGalleryError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                shouldThrowOnSave = false
            }
        }

        let store = CountingStore()
        let controller = BoardSnapshotGalleryController(store: store, maxCapacity: 4)
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        let baseline = BoardSnapshotRecord(
            dateKey: "2026-12-26",
            boardSize: 4,
            score: 2048,
            highestTile: 256,
            moveCount: 120,
            savedAt: t0
        )
        controller.record(baseline)
        XCTAssertEqual(store.saveCalls, 1)

        controller.record(baseline)
        XCTAssertEqual(store.saveCalls, 1)

        store.shouldThrowOnSave = true
        let failedUpdate = BoardSnapshotRecord(
            dateKey: "2026-12-27",
            boardSize: 4,
            score: 4096,
            highestTile: 512,
            moveCount: 200,
            savedAt: t0.addingTimeInterval(60)
        )
        controller.record(failedUpdate)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.shouldThrowOnSave = false
        controller.record(baseline)
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewAccessibilityLabels() {
        let emptyCard = BoardSnapshotGalleryCardView(snapshot: BoardSnapshotGallerySnapshot())
        XCTAssertEqual(emptyCard.statusAccessibilityLabel, "Snapshot gallery empty")

        let errorCard = BoardSnapshotGalleryCardView(
            snapshot: BoardSnapshotGallerySnapshot(),
            error: .corruptedData
        )
        XCTAssertEqual(errorCard.statusAccessibilityLabel, "Snapshot gallery error: corrupted data")
    }
    #endif
}
