import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileGoalTargetTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.tile.goal.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testSelectTargetRecordPersistAndReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_goal.v1"
        let store = UserDefaultsTileGoalTargetStore(userDefaults: defaults, key: key)
        let controller = TileGoalTargetController(store: store)

        XCTAssertTrue(controller.selectTarget(.tile1024))
        XCTAssertTrue(controller.recordReachedTile(512))
        XCTAssertFalse(controller.snapshot.isReached)
        XCTAssertEqual(controller.snapshot.progressFraction, 0.5, accuracy: 0.001)

        XCTAssertTrue(controller.recordReachedTile(1024))
        XCTAssertTrue(controller.snapshot.isReached)
        XCTAssertEqual(controller.snapshot.targetsHitCount, 1)

        let reloaded = TileGoalTargetController(store: store)
        XCTAssertEqual(reloaded.snapshot.targetTile, .tile1024)
        XCTAssertEqual(reloaded.snapshot.bestReachedTile, 1024)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.targetTile, .tile2048)
        XCTAssertEqual(reloaded.snapshot.bestReachedTile, 0)
        XCTAssertNil(reloaded.lastError)
    }

    func testInvalidTileAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_goal.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsTileGoalTargetStore(userDefaults: defaults, key: key)
        let controller = TileGoalTargetController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertFalse(controller.recordReachedTile(-4))
        XCTAssertEqual(controller.lastError, .invalidTileValue)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingTileGoalTargetStore: TileGoalTargetStore {
            var stored = TileGoalTargetSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> TileGoalTargetSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: TileGoalTargetSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = TileGoalTargetSnapshot()
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingTileGoalTargetStore()
        corruptedStore.loadError = TileGoalTargetError.corruptedData
        let corruptedController = TileGoalTargetController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.selectTarget(.tile1024))
        XCTAssertFalse(corruptedController.recordReachedTile(512))
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, TileGoalTargetSnapshot())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.selectTarget(.tile1024))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingTileGoalTargetStore()
        let saveFailController = TileGoalTargetController(store: saveFailStore)
        XCTAssertTrue(saveFailController.selectTarget(.tile1024))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = TileGoalTargetError.saveFailed
        XCTAssertFalse(saveFailController.recordReachedTile(512))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpSelectTargetAndRecordReachedTileSkipSaveAndPreserveLastError() {
        final class CountingTileGoalTargetStore: TileGoalTargetStore {
            var stored = TileGoalTargetSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> TileGoalTargetSnapshot {
                stored
            }

            func save(_ snapshot: TileGoalTargetSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = TileGoalTargetSnapshot()
                saveError = nil
            }
        }

        let store = CountingTileGoalTargetStore()
        let controller = TileGoalTargetController(store: store)
        XCTAssertFalse(controller.selectTarget(.tile2048))
        XCTAssertFalse(controller.recordReachedTile(0))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = TileGoalTargetError.saveFailed
        XCTAssertFalse(controller.selectTarget(.tile1024))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.selectTarget(.tile2048))
        XCTAssertFalse(controller.recordReachedTile(0))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordReachedTile(1024))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let chasing = TileGoalTargetCardView(
            snapshot: TileGoalTargetSnapshot(targetTile: .tile2048, bestReachedTile: 512)
        )
        XCTAssertEqual(chasing.visualState, .chasing)
        XCTAssertEqual(chasing.accessibilitySummary, "Tile goal 2048, best reached 512")

        let reached = TileGoalTargetCardView(
            snapshot: TileGoalTargetSnapshot(targetTile: .tile1024, bestReachedTile: 1024, targetsHitCount: 2)
        )
        XCTAssertEqual(reached.visualState, .reached)
        XCTAssertEqual(reached.accessibilitySummary, "Tile goal 1024 reached, total hits 2")
    }
    #endif
}
