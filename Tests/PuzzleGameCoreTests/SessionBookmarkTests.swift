import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionBookmarkTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.session.bookmark.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testAddPersistRemoveAndResetBookmarks() {
        let defaults = makeIsolatedDefaults()
        let key = "test.bookmarks.v1"
        let store = UserDefaultsSessionBookmarkStore(userDefaults: defaults, key: key)
        let controller = SessionBookmarkController(store: store)

        XCTAssertTrue(controller.snapshot.entries.isEmpty)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.addBookmark(label: " First 512 ", score: 4200, highestTile: 512, boardSize: 4))
        XCTAssertEqual(controller.snapshot.entries.count, 1)
        XCTAssertEqual(controller.snapshot.entries.first?.label, "First 512")

        let reloaded = SessionBookmarkController(store: store)
        XCTAssertEqual(reloaded.snapshot.entries.count, 1)
        XCTAssertEqual(reloaded.snapshot.highestSavedScore, 4200)

        let id = reloaded.snapshot.entries[0].id
        XCTAssertTrue(reloaded.removeBookmark(id: id))
        XCTAssertTrue(reloaded.snapshot.entries.isEmpty)

        XCTAssertTrue(reloaded.addBookmark(label: "Run 2", score: 1000, highestTile: 128, boardSize: 4))
        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.entries.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testEmptyLabelAndLimitErrors() {
        let store = InMemorySessionBookmarkStore(initialSnapshot: SessionBookmarkSnapshot(maxEntries: 2))
        let controller = SessionBookmarkController(store: store)

        XCTAssertFalse(controller.addBookmark(label: "   ", score: 100, highestTile: 16, boardSize: 4))
        XCTAssertEqual(controller.lastError, .emptyLabel)

        XCTAssertTrue(controller.addBookmark(label: "One", score: 200, highestTile: 32, boardSize: 4))
        XCTAssertTrue(controller.addBookmark(label: "Two", score: 500, highestTile: 64, boardSize: 4))
        XCTAssertTrue(controller.snapshot.isFull)

        XCTAssertFalse(controller.addBookmark(label: "Three", score: 900, highestTile: 128, boardSize: 4))
        XCTAssertEqual(controller.lastError, .limitReached(maxEntries: 2))
    }

    func testCorruptedDataSurfacesErrorAndRecoversOnReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.bookmarks.corrupt.v1"
        defaults.set(Data("not-json".utf8), forKey: key)

        let store = UserDefaultsSessionBookmarkStore(userDefaults: defaults, key: key)
        let controller = SessionBookmarkController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertTrue(controller.snapshot.entries.isEmpty)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertNil(defaults.data(forKey: key))
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingSessionBookmarkStore: SessionBookmarkStore {
            var stored = SessionBookmarkSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> SessionBookmarkSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: SessionBookmarkSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = SessionBookmarkSnapshot(maxEntries: stored.maxEntries)
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingSessionBookmarkStore()
        corruptedStore.loadError = SessionBookmarkError.corruptedData
        let corruptedController = SessionBookmarkController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.addBookmark(label: "Run", score: 500, highestTile: 64, boardSize: 4))
        XCTAssertFalse(corruptedController.removeBookmark(id: "missing"))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertTrue(corruptedController.snapshot.entries.isEmpty)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.addBookmark(label: "Run", score: 500, highestTile: 64, boardSize: 4))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingSessionBookmarkStore()
        let saveFailController = SessionBookmarkController(store: saveFailStore)
        XCTAssertTrue(saveFailController.addBookmark(label: "Saved", score: 800, highestTile: 128, boardSize: 4))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = SessionBookmarkError.saveFailed
        XCTAssertFalse(saveFailController.addBookmark(label: "Fail", score: 1000, highestTile: 256, boardSize: 4))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilityStrings() {
        let emptyCard = SessionBookmarkCardView(snapshot: SessionBookmarkSnapshot())
        XCTAssertEqual(emptyCard.visualState, .empty)
        XCTAssertEqual(emptyCard.accessibilitySummary, "No session bookmarks saved")

        let entry1 = SessionBookmarkEntry(label: "PB Run", score: 3200, highestTile: 256, boardSize: 4)
        let populatedCard = SessionBookmarkCardView(
            snapshot: SessionBookmarkSnapshot(entries: [entry1], maxEntries: 2)
        )
        XCTAssertEqual(populatedCard.visualState, .populated)
        XCTAssertEqual(populatedCard.accessibilitySummary, "1 session bookmark saved, best score 3200")

        let entry2 = SessionBookmarkEntry(label: "Late Night", score: 6400, highestTile: 512, boardSize: 4)
        let fullCard = SessionBookmarkCardView(
            snapshot: SessionBookmarkSnapshot(entries: [entry1, entry2], maxEntries: 2)
        )
        XCTAssertEqual(fullCard.visualState, .full)
        XCTAssertEqual(fullCard.accessibilitySummary, "Session bookmarks full, 2 of 2 saved")
    }
    #endif
}
