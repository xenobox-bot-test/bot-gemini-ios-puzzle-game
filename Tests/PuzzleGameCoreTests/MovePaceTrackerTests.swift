import Foundation
import XCTest
@testable import PuzzleGameCore

final class MovePaceTrackerTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.move.pace.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordPersistAndResetMovePace() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_pace.v1"
        let store = UserDefaultsMovePaceStore(userDefaults: defaults, key: key)
        let controller = MovePaceController(store: store)

        XCTAssertEqual(controller.snapshot.totalMoves, 0)
        XCTAssertEqual(controller.snapshot.averageMovesPerMinute, 0)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.recordSession(moves: 40, durationSeconds: 120))
        XCTAssertEqual(controller.snapshot.averageMovesPerMinute, 20.0, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.bestMovesPerMinute, 20.0, accuracy: 0.001)

        XCTAssertTrue(controller.recordSession(moves: 40, durationSeconds: 60))
        XCTAssertEqual(controller.snapshot.totalMoves, 80)
        XCTAssertEqual(controller.snapshot.bestMovesPerMinute, 40.0, accuracy: 0.001)

        let reloaded = MovePaceController(store: store)
        XCTAssertEqual(reloaded.snapshot.totalMoves, 80)
        XCTAssertEqual(reloaded.snapshot.bestMovesPerMinute, 40.0, accuracy: 0.001)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.totalMoves, 0)
        XCTAssertNil(reloaded.lastError)
        XCTAssertNil(defaults.data(forKey: key))
    }

    func testInvalidSessionAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_pace.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsMovePaceStore(userDefaults: defaults, key: key)
        let controller = MovePaceController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordSession(moves: 20, durationSeconds: 60))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.totalMoves, 0)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        XCTAssertFalse(controller.recordSession(moves: 0, durationSeconds: 60))
        XCTAssertEqual(controller.lastError, .invalidSession)

        XCTAssertFalse(controller.recordSession(moves: 10, durationSeconds: 0))
        XCTAssertEqual(controller.lastError, .invalidSession)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveStore: MovePaceStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored = MovePaceSnapshot()

            func load() throws -> MovePaceSnapshot {
                stored
            }

            func save(_ snapshot: MovePaceSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = MovePaceSnapshot()
            }
        }

        let store = FailingSaveStore()
        let controller = MovePaceController(store: store)
        XCTAssertTrue(controller.recordSession(moves: 40, durationSeconds: 120))
        XCTAssertEqual(controller.snapshot.totalMoves, 40)
        XCTAssertEqual(controller.snapshot.totalActiveSeconds, 120, accuracy: 0.001)

        store.shouldFail = true
        XCTAssertFalse(controller.recordSession(moves: 20, durationSeconds: 30))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.totalMoves, 40)
        XCTAssertEqual(controller.snapshot.totalActiveSeconds, 120, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.bestMovesPerMinute, 20.0, accuracy: 0.001)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilityStrings() {
        let idle = MovePaceCardView(snapshot: MovePaceSnapshot())
        XCTAssertEqual(idle.visualState, .idle)
        XCTAssertEqual(idle.accessibilitySummary, "No move pace data recorded yet")

        let steady = MovePaceCardView(snapshot: MovePaceSnapshot(totalMoves: 20, totalActiveSeconds: 60, bestMovesPerMinute: 25))
        XCTAssertEqual(steady.visualState, .steady)
        XCTAssertTrue(steady.accessibilitySummary.hasPrefix("Steady move pace"))

        let brisk = MovePaceCardView(snapshot: MovePaceSnapshot(totalMoves: 35, totalActiveSeconds: 60, bestMovesPerMinute: 40))
        XCTAssertEqual(brisk.visualState, .brisk)
        XCTAssertTrue(brisk.accessibilitySummary.hasPrefix("Brisk move pace"))
    }
    #endif
}
