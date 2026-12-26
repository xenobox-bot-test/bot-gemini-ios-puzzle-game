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
