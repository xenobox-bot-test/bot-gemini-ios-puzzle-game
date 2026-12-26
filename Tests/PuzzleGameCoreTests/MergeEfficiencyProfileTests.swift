import Foundation
import XCTest
@testable import PuzzleGameCore

final class MergeEfficiencyProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.merge.efficiency.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordPersistAndResetEfficiency() {
        let defaults = makeIsolatedDefaults()
        let key = "test.merge_efficiency.v1"
        let store = UserDefaultsMergeEfficiencyStore(userDefaults: defaults, key: key)
        let controller = MergeEfficiencyController(store: store)

        XCTAssertTrue(controller.recordRun(moves: 50, scoreGained: 400))
        XCTAssertEqual(controller.snapshot.averageScorePerMove, 8.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.bestScorePerMove, 8.0, accuracy: 0.001)

        XCTAssertTrue(controller.recordRun(moves: 50, scoreGained: 800))
        XCTAssertEqual(controller.snapshot.totalMoves, 100)
        XCTAssertEqual(controller.snapshot.totalScoreGained, 1200)
        XCTAssertEqual(controller.snapshot.averageScorePerMove, 12.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.bestScorePerMove, 16.0, accuracy: 0.001)

        let reloaded = MergeEfficiencyController(store: store)
        XCTAssertEqual(reloaded.snapshot.totalMoves, 100)
        XCTAssertEqual(reloaded.snapshot.bestScorePerMove, 16.0, accuracy: 0.001)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.totalMoves, 0)
        XCTAssertNil(reloaded.lastError)
    }

    func testInvalidRunAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.merge_efficiency.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsMergeEfficiencyStore(userDefaults: defaults, key: key)
        let controller = MergeEfficiencyController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordRun(moves: 10, scoreGained: 100))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.totalMoves, 0)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        XCTAssertFalse(controller.recordRun(moves: 0, scoreGained: 100))
        XCTAssertEqual(controller.lastError, .invalidRun)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveStore: MergeEfficiencyStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored = MergeEfficiencySnapshot()

            func load() throws -> MergeEfficiencySnapshot {
                stored
            }

            func save(_ snapshot: MergeEfficiencySnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = MergeEfficiencySnapshot()
            }
        }

        let store = FailingSaveStore()
        let controller = MergeEfficiencyController(store: store)
        XCTAssertTrue(controller.recordRun(moves: 10, scoreGained: 100))
        XCTAssertEqual(controller.snapshot.totalMoves, 10)
        XCTAssertEqual(controller.snapshot.totalScoreGained, 100)

        store.shouldFail = true
        XCTAssertFalse(controller.recordRun(moves: 5, scoreGained: 200))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.totalMoves, 10)
        XCTAssertEqual(controller.snapshot.totalScoreGained, 100)
        XCTAssertEqual(controller.snapshot.bestScorePerMove, 10.0, accuracy: 0.001)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let idle = MergeEfficiencyCardView(snapshot: MergeEfficiencySnapshot())
        XCTAssertEqual(idle.visualState, .idle)
        XCTAssertEqual(idle.accessibilitySummary, "No merge efficiency data yet")

        let developing = MergeEfficiencyCardView(
            snapshot: MergeEfficiencySnapshot(totalMoves: 10, totalScoreGained: 60, bestScorePerMove: 6)
        )
        XCTAssertEqual(developing.visualState, .developing)
        XCTAssertTrue(developing.accessibilitySummary.hasPrefix("Developing merge efficiency"))

        let efficient = MergeEfficiencyCardView(
            snapshot: MergeEfficiencySnapshot(totalMoves: 10, totalScoreGained: 150, bestScorePerMove: 18)
        )
        XCTAssertEqual(efficient.visualState, .efficient)
        XCTAssertTrue(efficient.accessibilitySummary.hasPrefix("Strong merge efficiency"))
    }
    #endif
}
