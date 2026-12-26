import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardPowerUpTests: XCTestCase {
    func testInventoryGrantConsumeAndZeroFloor() {
        var snapshot = BoardPowerUpInventorySnapshot(shuffle: 1, removeLowestTile: 0, extraUndo: 2)
        XCTAssertEqual(snapshot.totalCount, 3)
        XCTAssertTrue(snapshot.canConsume(.shuffle))
        XCTAssertFalse(snapshot.canConsume(.removeLowestTile))

        XCTAssertTrue(snapshot.consume(.shuffle))
        XCTAssertFalse(snapshot.consume(.shuffle))
        XCTAssertEqual(snapshot.count(for: .shuffle), 0)

        snapshot.grant(.removeLowestTile, amount: 3)
        XCTAssertEqual(snapshot.count(for: .removeLowestTile), 3)
        snapshot.grant(.removeLowestTile, amount: -5)
        XCTAssertEqual(snapshot.count(for: .removeLowestTile), 3)
    }

    func testControllerRemovesLowestTileAndRejectsEmptyOrFinishedBoard() {
        let store = InMemoryBoardPowerUpStore(initialSnapshot: BoardPowerUpInventorySnapshot(shuffle: 0, removeLowestTile: 1, extraUndo: 0))
        let controller = BoardPowerUpController(store: store)

        let emptyBoard = GameBoard(cells: [
            [0, 0],
            [0, 0]
        ])
        XCTAssertNil(controller.applyRemoveLowestTile(to: emptyBoard))
        XCTAssertEqual(controller.lastUsageError, .noEligibleTile)
        XCTAssertEqual(controller.snapshot.count(for: .removeLowestTile), 1)

        let activeBoard = GameBoard(cells: [
            [4, 2],
            [8, 0]
        ], score: 32)
        let updated = controller.applyRemoveLowestTile(to: activeBoard)
        XCTAssertEqual(updated?.cells[0][1], 0)
        XCTAssertEqual(updated?.score, 32)
        XCTAssertEqual(controller.snapshot.count(for: .removeLowestTile), 0)
        XCTAssertNil(controller.lastUsageError)

        XCTAssertNil(controller.applyRemoveLowestTile(to: activeBoard))
        XCTAssertEqual(controller.lastUsageError, .outOfStock(.removeLowestTile))

        let wonBoard = GameBoard(cells: [
            [2048, 2],
            [4, 8]
        ])
        XCTAssertNil(controller.applyRemoveLowestTile(to: wonBoard))
        XCTAssertEqual(controller.lastUsageError, .boardFinished)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "BoardPowerUpTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.power_ups.v1"
        let store = UserDefaultsBoardPowerUpStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let snapshot = BoardPowerUpInventorySnapshot(shuffle: 4, removeLowestTile: 1, extraUndo: 3)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("bad".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardPowerUpStoreError, .corruptedData)
        }

        let future = BoardPowerUpInventorySnapshot(schemaVersion: 9)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardPowerUpStoreError, .unsupportedSchemaVersion(9))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        let suiteName = "BoardPowerUpTests.guards.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.power_ups.corrupt.v1"
        defaults.set(Data("bad".utf8), forKey: key)
        let corruptStore = UserDefaultsBoardPowerUpStore(userDefaults: defaults, key: key)
        let corruptController = BoardPowerUpController(store: corruptStore)
        XCTAssertEqual(corruptController.lastStoreError, .corruptedData)

        corruptController.grant(.shuffle, amount: 2)
        XCTAssertFalse(corruptController.consume(.shuffle))
        let board = GameBoard(cells: [[4, 2], [8, 0]])
        XCTAssertNil(corruptController.applyRemoveLowestTile(to: board))
        XCTAssertEqual(corruptController.lastStoreError, .corruptedData)
        XCTAssertEqual(corruptController.snapshot.count(for: .shuffle), 2)
        XCTAssertEqual(defaults.data(forKey: key), Data("bad".utf8))

        final class FailingSaveStore: BoardPowerUpStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored: BoardPowerUpInventorySnapshot?

            func load() throws -> BoardPowerUpInventorySnapshot? {
                stored
            }

            func save(_ snapshot: BoardPowerUpInventorySnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let failingStore = FailingSaveStore()
        let controller = BoardPowerUpController(store: failingStore)
        XCTAssertEqual(controller.snapshot.count(for: .removeLowestTile), 2)

        failingStore.shouldFail = true
        controller.grant(.shuffle, amount: 3)
        XCTAssertEqual(controller.lastStoreError, .corruptedData)
        XCTAssertEqual(controller.snapshot.count(for: .shuffle), 2)
        XCTAssertFalse(controller.consume(.shuffle))
        XCTAssertEqual(controller.snapshot.count(for: .shuffle), 2)
        XCTAssertNil(controller.applyRemoveLowestTile(to: board))
        XCTAssertEqual(controller.snapshot.count(for: .removeLowestTile), 2)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPowerUpBarViewEnabledStatesAndAccessibility() {
        var selected: BoardPowerUpType?
        let snapshot = BoardPowerUpInventorySnapshot(shuffle: 1, removeLowestTile: 0, extraUndo: 2)
        let activeBar = BoardPowerUpBarView(snapshot: snapshot, isBoardFinished: false) {
            selected = $0
        }
        XCTAssertTrue(activeBar.isEnabled(.shuffle))
        XCTAssertFalse(activeBar.isEnabled(.removeLowestTile))
        XCTAssertEqual(activeBar.accessibilityLabel(for: .shuffle), "Shuffle, 1 remaining")
        activeBar.onSelectPowerUp(.shuffle)
        XCTAssertEqual(selected, .shuffle)

        let finishedBar = BoardPowerUpBarView(snapshot: snapshot, isBoardFinished: true) { _ in }
        XCTAssertFalse(finishedBar.isEnabled(.shuffle))
        XCTAssertFalse(finishedBar.isEnabled(.extraUndo))
    }
    #endif
}
