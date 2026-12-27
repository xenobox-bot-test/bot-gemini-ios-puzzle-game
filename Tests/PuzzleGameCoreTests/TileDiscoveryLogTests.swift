import XCTest
@testable import PuzzleGameCore

final class TileDiscoveryLogTests: XCTestCase {
    func testRecordTracksUniqueTilesCountsAndEarliestTimestamp() {
        let controller = TileDiscoveryLogController(store: InMemoryTileDiscoveryLogStore())
        let firstDate = Date(timeIntervalSince1970: 1_700_000_000)
        let laterDate = Date(timeIntervalSince1970: 1_700_000_500)

        XCTAssertTrue(controller.record(tileValue: 64, at: laterDate))
        XCTAssertTrue(controller.record(tileValue: 64, at: firstDate))
        XCTAssertTrue(controller.record(tileValue: 128, at: laterDate))

        XCTAssertEqual(controller.snapshot.totalUniqueTiles, 2)
        XCTAssertEqual(controller.snapshot.highestDiscoveredTile, 128)
        XCTAssertEqual(controller.snapshot.entry(for: 64)?.discoveryCount, 2)
        XCTAssertEqual(controller.snapshot.entry(for: 64)?.firstDiscoveredAt, firstDate)
        XCTAssertEqual(controller.snapshot.latestDiscovery?.tileValue, 128)
        XCTAssertTrue(controller.snapshot.hasDiscovered(64))
        XCTAssertFalse(controller.snapshot.hasDiscovered(256))
    }

    func testRecordBoardValuesFiltersInvalidAndReturnsNewDiscoveryCount() {
        let controller = TileDiscoveryLogController(store: InMemoryTileDiscoveryLogStore())
        let now = Date(timeIntervalSince1970: 1_700_001_000)

        let firstBatch = controller.recordBoardValues([0, 1, 2, 4, 4, 8], at: now)
        XCTAssertEqual(firstBatch, 3)
        XCTAssertEqual(controller.snapshot.totalUniqueTiles, 3)

        let secondBatch = controller.recordBoardValues([4, 8, 16], at: now.addingTimeInterval(30))
        XCTAssertEqual(secondBatch, 1)
        XCTAssertEqual(controller.snapshot.entry(for: 4)?.discoveryCount, 2)
        XCTAssertEqual(controller.snapshot.highestDiscoveredTile, 16)
    }

    func testInvalidTileValueSetsErrorWithoutMutatingSnapshot() {
        let controller = TileDiscoveryLogController(store: InMemoryTileDiscoveryLogStore())
        XCTAssertFalse(controller.record(tileValue: 1))
        XCTAssertEqual(controller.lastError, .invalidTileValue)
        XCTAssertEqual(controller.snapshot, TileDiscoveryLogSnapshot())
        XCTAssertEqual(
            TileDiscoveryLogError.invalidTileValue.userFacingMessage,
            "Discovered tile value must be a power of 2 (at least 2)."
        )
    }

    func testNonPowerOfTwoTileValuesAreRejectedAndFiltered() {
        let filteredSnapshot = TileDiscoveryLogSnapshot(entries: [
            TileDiscoveryEntry(tileValue: 3, firstDiscoveredAt: Date(timeIntervalSince1970: 10)),
            TileDiscoveryEntry(tileValue: 4, firstDiscoveredAt: Date(timeIntervalSince1970: 20)),
            TileDiscoveryEntry(tileValue: 6, firstDiscoveredAt: Date(timeIntervalSince1970: 30))
        ])
        XCTAssertEqual(filteredSnapshot.totalUniqueTiles, 1)
        XCTAssertEqual(filteredSnapshot.highestDiscoveredTile, 4)

        let controller = TileDiscoveryLogController(store: InMemoryTileDiscoveryLogStore())
        XCTAssertFalse(controller.record(tileValue: 3))
        XCTAssertEqual(controller.lastError, .invalidTileValue)
        XCTAssertEqual(controller.snapshot, TileDiscoveryLogSnapshot())

        let newlyAdded = controller.recordBoardValues([-2, 0, 1, 3, 6, 8, 100])
        XCTAssertEqual(newlyAdded, 1)
        XCTAssertEqual(controller.snapshot.highestDiscoveredTile, 8)
        XCTAssertTrue(controller.snapshot.hasDiscovered(8))
        XCTAssertFalse(controller.snapshot.hasDiscovered(3))
        XCTAssertFalse(controller.snapshot.hasDiscovered(100))
    }

    func testUserDefaultsPersistenceAndReset() {
        let suiteName = "TileDiscoveryLogTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.tile_discovery_log"
        let store = UserDefaultsTileDiscoveryLogStore(userDefaults: defaults, key: key)
        let first = TileDiscoveryLogController(store: store)
        let date = Date(timeIntervalSince1970: 1_700_002_000)
        XCTAssertTrue(first.record(tileValue: 256, at: date))

        let reloaded = TileDiscoveryLogController(store: store)
        XCTAssertTrue(reloaded.snapshot.hasDiscovered(256))
        XCTAssertEqual(reloaded.snapshot.entry(for: 256)?.firstDiscoveredAt, date)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, TileDiscoveryLogSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedUserDefaultsDataSetsCorruptedDataError() {
        let suiteName = "TileDiscoveryLogTests.corrupt.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.tile_discovery_log.corrupt"
        defaults.set(Data("invalid-json".utf8), forKey: key)

        let store = UserDefaultsTileDiscoveryLogStore(userDefaults: defaults, key: key)
        let controller = TileDiscoveryLogController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot, TileDiscoveryLogSnapshot())

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingTileDiscoveryLogStore: TileDiscoveryLogStore {
            var stored = TileDiscoveryLogSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> TileDiscoveryLogSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: TileDiscoveryLogSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = TileDiscoveryLogSnapshot()
                loadError = nil
                saveError = nil
            }
        }

        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let corruptedStore = FailingTileDiscoveryLogStore()
        corruptedStore.loadError = TileDiscoveryLogError.corruptedData
        let corruptedController = TileDiscoveryLogController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.record(tileValue: 64, at: now))
        XCTAssertEqual(corruptedController.recordBoardValues([2, 4, 8], at: now), 0)
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, TileDiscoveryLogSnapshot())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.record(tileValue: 64, at: now))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingTileDiscoveryLogStore()
        let saveFailController = TileDiscoveryLogController(store: saveFailStore)
        XCTAssertTrue(saveFailController.record(tileValue: 32, at: now))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = TileDiscoveryLogError.saveFailed
        XCTAssertFalse(saveFailController.record(tileValue: 64, at: now))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpRecordBoardValuesPreservesLastErrorAfterSaveFailure() {
        final class FailingTileDiscoveryLogStore: TileDiscoveryLogStore {
            var stored = TileDiscoveryLogSnapshot()
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> TileDiscoveryLogSnapshot {
                stored
            }

            func save(_ snapshot: TileDiscoveryLogSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = TileDiscoveryLogSnapshot()
                saveError = nil
            }
        }

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = FailingTileDiscoveryLogStore()
        let controller = TileDiscoveryLogController(store: store)
        XCTAssertTrue(controller.record(tileValue: 32, at: now))
        let baseline = controller.snapshot

        store.saveError = TileDiscoveryLogError.saveFailed
        XCTAssertFalse(controller.record(tileValue: 64, at: now))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, baseline)
        let savesBeforeNoOp = store.saveCalls

        store.saveError = nil
        XCTAssertEqual(controller.recordBoardValues([], at: now), 0)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        XCTAssertEqual(controller.recordBoardValues([0, -2, 3], at: now), 0)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        XCTAssertEqual(controller.recordBoardValues([64], at: now), 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.highestDiscoveredTile, 64)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStateAndAccessibilitySummary() {
        let emptyCard = TileDiscoveryLogCardView(snapshot: TileDiscoveryLogSnapshot())
        XCTAssertEqual(emptyCard.visualState, .empty)
        XCTAssertEqual(emptyCard.accessibilitySummary, "No tiles discovered yet")
        _ = emptyCard.body

        let populatedCard = TileDiscoveryLogCardView(
            snapshot: TileDiscoveryLogSnapshot(
                entries: [
                    TileDiscoveryEntry(tileValue: 64, firstDiscoveredAt: Date(timeIntervalSince1970: 100)),
                    TileDiscoveryEntry(tileValue: 128, firstDiscoveredAt: Date(timeIntervalSince1970: 200))
                ]
            )
        )
        XCTAssertEqual(populatedCard.visualState, .populated)
        XCTAssertEqual(
            populatedCard.accessibilitySummary,
            "Discovered 2 unique tiles, highest 128, latest 128"
        )
        _ = populatedCard.body
    }
    #endif
}
