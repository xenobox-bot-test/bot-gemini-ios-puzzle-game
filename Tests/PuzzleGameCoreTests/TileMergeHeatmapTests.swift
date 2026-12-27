import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileMergeHeatmapTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.tile.merge.heatmap.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordMergeIntensityResizeAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_merge_heatmap.v1"
        let store = UserDefaultsTileMergeHeatmapStore(userDefaults: defaults, key: key)
        let controller = TileMergeHeatmapController(store: store, defaultBoardSize: 4)

        XCTAssertTrue(controller.snapshot.isEmpty)
        XCTAssertNil(controller.snapshot.hottestCoordinate)

        XCTAssertTrue(controller.recordMerge(row: 0, column: 0, count: 2))
        XCTAssertTrue(controller.recordMerge(row: 3, column: 3, count: 4))
        XCTAssertEqual(controller.snapshot.totalMerges, 6)
        XCTAssertEqual(controller.snapshot.maxCellMerges, 4)
        XCTAssertEqual(controller.snapshot.hottestCoordinate, TileMergeHeatmapCoordinate(row: 3, column: 3))
        XCTAssertEqual(controller.snapshot.normalizedIntensity(row: 0, column: 0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.normalizedIntensity(row: 3, column: 3), 1.0, accuracy: 0.0001)

        let reloaded = TileMergeHeatmapController(store: store, defaultBoardSize: 4)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        XCTAssertTrue(reloaded.resizeBoard(to: 5))
        XCTAssertEqual(reloaded.snapshot.boardSize, 5)
        XCTAssertEqual(reloaded.snapshot.counts.count, 25)
        XCTAssertTrue(reloaded.snapshot.isEmpty)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.boardSize, 5)
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndCorruptedDataProtection() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_merge_heatmap.corrupt.v1"
        let broken = Data("bad-json".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsTileMergeHeatmapStore(userDefaults: defaults, key: key)
        let controller = TileMergeHeatmapController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordMerge(row: 0, column: 0))
        XCTAssertFalse(controller.resizeBoard(to: 6))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let wrongSizePayload = Data(#"{"boardSize":4,"counts":[1,2,3]}"#.utf8)
        defaults.set(wrongSizePayload, forKey: key)
        let wrongSizeController = TileMergeHeatmapController(store: store)
        XCTAssertEqual(wrongSizeController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), wrongSizePayload)

        wrongSizeController.reset()
        XCTAssertNil(wrongSizeController.lastError)
        XCTAssertFalse(wrongSizeController.recordMerge(row: 4, column: 0))
        XCTAssertEqual(wrongSizeController.lastError, .outOfBounds)
        XCTAssertFalse(wrongSizeController.recordMerge(row: 0, column: 0, count: -2))
        XCTAssertEqual(wrongSizeController.lastError, .invalidCount)
        XCTAssertFalse(wrongSizeController.resizeBoard(to: 1))
        XCTAssertEqual(wrongSizeController.lastError, .invalidBoardSize)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: TileMergeHeatmapStore {
            var stored: TileMergeHeatmapSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> TileMergeHeatmapSnapshot? {
                stored
            }

            func save(_ snapshot: TileMergeHeatmapSnapshot) throws {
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
        let controller = TileMergeHeatmapController(store: store, defaultBoardSize: 4)
        XCTAssertFalse(controller.recordMerge(row: 0, column: 0, count: 0))
        XCTAssertFalse(controller.resizeBoard(to: 4))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = TileMergeHeatmapError.saveFailed
        XCTAssertFalse(controller.recordMerge(row: 1, column: 1, count: 1))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.recordMerge(row: 1, column: 1, count: 0))
        XCTAssertFalse(controller.resizeBoard(to: 4))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordMerge(row: 1, column: 1, count: 2))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    func testMergeCountOverflowIsRejectedWithoutCrashingOrSaving() {
        final class CountingStore: TileMergeHeatmapStore {
            var stored: TileMergeHeatmapSnapshot?
            var saveCalls = 0

            func load() throws -> TileMergeHeatmapSnapshot? {
                stored
            }

            func save(_ snapshot: TileMergeHeatmapSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        var initialCounts = Array(repeating: 0, count: 16)
        initialCounts[0] = Int.max - 2
        initialCounts[1] = 10
        let initial = TileMergeHeatmapSnapshot(boardSize: 4, counts: initialCounts)
        XCTAssertFalse(initial.isEmpty)
        XCTAssertEqual(initial.totalMerges, Int.max)

        let store = CountingStore()
        store.stored = initial
        let controller = TileMergeHeatmapController(store: store, defaultBoardSize: 4)

        XCTAssertFalse(controller.recordMerge(row: 0, column: 0, count: 5))
        XCTAssertEqual(controller.lastError, .countOverflow)
        XCTAssertEqual(store.saveCalls, 0)
        XCTAssertEqual(controller.snapshot.count(row: 0, column: 0), Int.max - 2)

        XCTAssertTrue(controller.recordMerge(row: 0, column: 0, count: 2))
        XCTAssertEqual(controller.snapshot.count(row: 0, column: 0), Int.max)
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = TileMergeHeatmapCardView(snapshot: TileMergeHeatmapSnapshot(boardSize: 4))
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        var counts = Array(repeating: 0, count: 16)
        counts[15] = 7
        let active = TileMergeHeatmapCardView(snapshot: TileMergeHeatmapSnapshot(boardSize: 4, counts: counts))
        XCTAssertEqual(active.visualState, .active)
        _ = active.body

        let banner = TileMergeHeatmapErrorBannerView(error: .outOfBounds, onReset: {})
        _ = banner.body
    }
    #endif
}
