import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveSequenceBookmarkTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.move.sequence.bookmark.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testAddRenameRemoveCapacityAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_sequence_bookmark.v1"
        let store = UserDefaultsMoveSequenceBookmarkStore(userDefaults: defaults, key: key)
        let controller = MoveSequenceBookmarkController(store: store, maxEntries: 2)

        XCTAssertTrue(controller.addBookmark(id: "b1", title: "Corner Setup", moveCount: 40, score: 620, highestTile: 128))
        XCTAssertTrue(controller.addBookmark(id: "b2", title: "Pre-512 Merge", moveCount: 82, score: 1840, highestTile: 256))
        XCTAssertTrue(controller.snapshot.isFull)
        XCTAssertFalse(controller.addBookmark(id: "b3", title: "Overflow", moveCount: 90, score: 2100, highestTile: 512))
        XCTAssertEqual(controller.lastError, .capacityReached)

        XCTAssertTrue(controller.renameBookmark(id: "b1", to: "Locked Corner"))
        XCTAssertEqual(controller.snapshot.entries.first(where: { $0.id == "b1" })?.title, "Locked Corner")
        XCTAssertNil(controller.lastError)

        let reloaded = MoveSequenceBookmarkController(store: store, maxEntries: 2)
        XCTAssertEqual(reloaded.snapshot.entries.count, 2)
        XCTAssertTrue(reloaded.removeBookmark(id: "b2"))
        XCTAssertEqual(reloaded.snapshot.entries.count, 1)

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidTitleGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_sequence_bookmark.corrupt.v1"
        let payload = Data("broken".utf8)
        defaults.set(payload, forKey: key)

        let store = UserDefaultsMoveSequenceBookmarkStore(userDefaults: defaults, key: key)
        let controller = MoveSequenceBookmarkController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.addBookmark(title: "Test", moveCount: 1, score: 2, highestTile: 2))
        XCTAssertFalse(controller.renameBookmark(id: "b1", to: "New"))
        XCTAssertFalse(controller.removeBookmark(id: "b1"))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), payload)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertFalse(controller.addBookmark(title: "   ", moveCount: 1, score: 2, highestTile: 2))
        XCTAssertEqual(controller.lastError, .invalidTitle)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: MoveSequenceBookmarkStore {
            var stored: MoveSequenceBookmarkSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> MoveSequenceBookmarkSnapshot? {
                stored
            }

            func save(_ snapshot: MoveSequenceBookmarkSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = MoveSequenceBookmarkController(store: store)
        XCTAssertTrue(controller.addBookmark(id: "b1", title: "Opening", moveCount: 5, score: 24, highestTile: 8))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = MoveSequenceBookmarkError.saveFailed
        XCTAssertFalse(controller.renameBookmark(id: "b1", to: "Midgame"))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.renameBookmark(id: "b1", to: "Opening"))
        XCTAssertFalse(controller.removeBookmark(id: "missing"))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.renameBookmark(id: "b1", to: "Midgame"))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    func testDuplicateBookmarkIDIsRejectedWithoutSavingAndPreservesExistingEntry() {
        final class CountingStore: MoveSequenceBookmarkStore {
            var stored: MoveSequenceBookmarkSnapshot?
            var saveCalls = 0

            func load() throws -> MoveSequenceBookmarkSnapshot? {
                stored
            }

            func save(_ snapshot: MoveSequenceBookmarkSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = CountingStore()
        let controller = MoveSequenceBookmarkController(store: store, maxEntries: 1)
        XCTAssertTrue(controller.addBookmark(id: "b1", title: "Original", moveCount: 12, score: 120, highestTile: 32))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertTrue(controller.snapshot.isFull)

        XCTAssertFalse(controller.addBookmark(id: "b1", title: "Duplicate", moveCount: 99, score: 999, highestTile: 512))
        XCTAssertEqual(controller.lastError, .duplicateID)
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.snapshot.entries.count, 1)
        XCTAssertEqual(controller.snapshot.entries.first?.title, "Original")
        XCTAssertEqual(controller.snapshot.entries.first?.moveCount, 12)

        XCTAssertTrue(controller.renameBookmark(id: "b1", to: "Updated"))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.entries.first?.title, "Updated")
        XCTAssertTrue(controller.removeBookmark(id: "b1"))
        XCTAssertTrue(controller.snapshot.isEmpty)
    }

    func testPersistedDuplicateBookmarkIDsAreRejectedAsCorruptedData() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_sequence_bookmark.duplicate_ids.v1"
        let duplicateSnapshot = MoveSequenceBookmarkSnapshot(
            entries: [
                MoveSequenceBookmarkEntry(id: "dup", title: "First", moveCount: 1, score: 2, highestTile: 2),
                MoveSequenceBookmarkEntry(id: "dup", title: "Second", moveCount: 2, score: 4, highestTile: 4)
            ],
            maxEntries: 5
        )
        let data = try JSONEncoder().encode(duplicateSnapshot)
        defaults.set(data, forKey: key)

        let store = UserDefaultsMoveSequenceBookmarkStore(userDefaults: defaults, key: key)
        let controller = MoveSequenceBookmarkController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertTrue(controller.snapshot.isEmpty)
        XCTAssertEqual(defaults.data(forKey: key), data)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = MoveSequenceBookmarkCardView(snapshot: MoveSequenceBookmarkSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        var removedID: String?
        let entry = MoveSequenceBookmarkEntry(id: "b1", title: "Big Merge", moveCount: 50, score: 1200, highestTile: 256)
        let full = MoveSequenceBookmarkCardView(
            snapshot: MoveSequenceBookmarkSnapshot(entries: [entry], maxEntries: 1),
            onRemove: { removedID = $0 }
        )
        XCTAssertEqual(full.visualState, .full)
        full.onRemove?("b1")
        XCTAssertEqual(removedID, "b1")
        _ = full.body

        let banner = MoveSequenceBookmarkErrorBannerView(error: .capacityReached, onReset: {})
        _ = banner.body
    }
    #endif
}
