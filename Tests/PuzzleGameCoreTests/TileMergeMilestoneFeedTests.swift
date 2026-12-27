import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileMergeMilestoneFeedTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.tile.merge.milestone.feed.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordPinUnpinCapacityAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_merge_milestone_feed.v1"
        let store = UserDefaultsTileMergeMilestoneFeedStore(userDefaults: defaults, key: key)
        let controller = TileMergeMilestoneFeedController(store: store, maxEntries: 2)
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        XCTAssertTrue(controller.recordMilestone(tileValue: 64, moveCount: 30, at: t0))
        XCTAssertTrue(controller.recordMilestone(tileValue: 128, moveCount: 55, at: t0.addingTimeInterval(60)))
        XCTAssertTrue(controller.pinEntry(id: "64-30"))
        XCTAssertEqual(controller.snapshot.pinnedEntry?.tileValue, 64)

        XCTAssertTrue(controller.recordMilestone(tileValue: 256, moveCount: 90, at: t0.addingTimeInterval(120)))
        XCTAssertEqual(controller.snapshot.entries.count, 2)
        XCTAssertNil(controller.snapshot.pinnedEntry)
        XCTAssertEqual(controller.snapshot.highestTileReached, 256)

        let reloaded = TileMergeMilestoneFeedController(store: store, maxEntries: 2)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.entries.count, 2)
        XCTAssertTrue(reloaded.pinEntry(id: "256-90"))
        XCTAssertTrue(reloaded.unpin())
        XCTAssertNil(reloaded.snapshot.pinnedEntryID)

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidMilestoneGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_merge_milestone_feed.corrupt.v1"
        let payload = Data("broken".utf8)
        defaults.set(payload, forKey: key)

        let store = UserDefaultsTileMergeMilestoneFeedStore(userDefaults: defaults, key: key)
        let controller = TileMergeMilestoneFeedController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordMilestone(tileValue: 64, moveCount: 10))
        XCTAssertFalse(controller.pinEntry(id: "64-10"))
        XCTAssertFalse(controller.unpin())
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), payload)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertFalse(controller.recordMilestone(tileValue: 3, moveCount: 5))
        XCTAssertEqual(controller.lastError, .invalidMilestone)
        XCTAssertFalse(controller.recordMilestone(tileValue: 64, moveCount: -1))
        XCTAssertEqual(controller.lastError, .invalidMilestone)
    }

    func testDuplicateAndNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: TileMergeMilestoneFeedStore {
            var stored: TileMergeMilestoneFeedSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> TileMergeMilestoneFeedSnapshot? {
                stored
            }

            func save(_ snapshot: TileMergeMilestoneFeedSnapshot) throws {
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
        let controller = TileMergeMilestoneFeedController(store: store)
        XCTAssertFalse(controller.unpin())
        XCTAssertFalse(controller.pinEntry(id: "missing"))
        XCTAssertEqual(store.saveCalls, 0)

        XCTAssertTrue(controller.recordMilestone(tileValue: 64, moveCount: 25))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = TileMergeMilestoneFeedError.saveFailed
        XCTAssertFalse(controller.recordMilestone(tileValue: 128, moveCount: 50))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.recordMilestone(tileValue: 64, moveCount: 25))
        XCTAssertFalse(controller.unpin())
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.pinEntry(id: "64-25"))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = TileMergeMilestoneFeedCardView(snapshot: TileMergeMilestoneFeedSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        var pinnedID: String?
        var didUnpin = false
        let entry = TileMergeMilestoneFeedEntry(tileValue: 128, moveCount: 40)
        let pinned = TileMergeMilestoneFeedCardView(
            snapshot: TileMergeMilestoneFeedSnapshot(entries: [entry], maxEntries: 4, pinnedEntryID: entry.id),
            onPin: { pinnedID = $0 },
            onUnpin: { didUnpin = true }
        )
        XCTAssertEqual(pinned.visualState, .pinned)
        XCTAssertTrue(pinned.accessibilitySummary.contains("128"))
        pinned.onUnpin?()
        pinned.onPin?(entry.id)
        XCTAssertTrue(didUnpin)
        XCTAssertEqual(pinnedID, entry.id)
        _ = pinned.body

        let banner = TileMergeMilestoneFeedErrorBannerView(error: .corruptedData, onReset: {})
        _ = banner.body
    }
    #endif
}
