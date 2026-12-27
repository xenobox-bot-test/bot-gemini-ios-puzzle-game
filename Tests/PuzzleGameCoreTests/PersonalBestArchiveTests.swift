import Foundation
import XCTest
@testable import PuzzleGameCore

final class PersonalBestArchiveTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.personal.best.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordPersistAndResetAcrossBoardSizes() {
        let defaults = makeIsolatedDefaults()
        let key = "test.personal_best.v1"
        let store = UserDefaultsPersonalBestArchiveStore(userDefaults: defaults, key: key)
        let controller = PersonalBestArchiveController(store: store)

        XCTAssertTrue(controller.recordRun(boardSize: 4, score: 2400, highestTile: 256))
        XCTAssertFalse(controller.recordRun(boardSize: 4, score: 1800, highestTile: 128))
        XCTAssertTrue(controller.recordRun(boardSize: 5, score: 5000, highestTile: 512))
        XCTAssertTrue(controller.recordRun(boardSize: 4, score: 2000, highestTile: 512))

        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 2400)
        XCTAssertEqual(controller.bestEntry(for: 4)?.highestTile, 512)
        XCTAssertEqual(controller.snapshot.overallBestScore, 5000)

        let reloaded = PersonalBestArchiveController(store: store)
        XCTAssertEqual(reloaded.snapshot.sortedEntries.map(\.boardSize), [4, 5])

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.entriesBySize.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testInvalidBoardSizeAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.personal_best.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsPersonalBestArchiveStore(userDefaults: defaults, key: key)
        let controller = PersonalBestArchiveController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordRun(boardSize: 4, score: 1200, highestTile: 128))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertTrue(controller.snapshot.entriesBySize.isEmpty)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        XCTAssertFalse(controller.recordRun(boardSize: 1, score: 100, highestTile: 16))
        XCTAssertEqual(controller.lastError, .invalidBoardSize)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveStore: PersonalBestArchiveStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored = PersonalBestArchiveSnapshot()

            func load() throws -> PersonalBestArchiveSnapshot {
                stored
            }

            func save(_ snapshot: PersonalBestArchiveSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = PersonalBestArchiveSnapshot()
            }
        }

        let store = FailingSaveStore()
        let controller = PersonalBestArchiveController(store: store)
        XCTAssertTrue(controller.recordRun(boardSize: 4, score: 2400, highestTile: 256))
        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 2400)

        store.shouldFail = true
        XCTAssertFalse(controller.recordRun(boardSize: 4, score: 3600, highestTile: 512))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 2400)
        XCTAssertEqual(controller.bestEntry(for: 4)?.highestTile, 256)
    }

    func testNoOpRunPreservesLastErrorAfterSaveFailure() {
        final class FailingSaveStore: PersonalBestArchiveStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored = PersonalBestArchiveSnapshot()

            func load() throws -> PersonalBestArchiveSnapshot {
                stored
            }

            func save(_ snapshot: PersonalBestArchiveSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = PersonalBestArchiveSnapshot()
            }
        }

        let store = FailingSaveStore()
        let controller = PersonalBestArchiveController(store: store)
        XCTAssertTrue(controller.recordRun(boardSize: 4, score: 2400, highestTile: 256))

        store.shouldFail = true
        XCTAssertFalse(controller.recordRun(boardSize: 4, score: 3600, highestTile: 512))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 2400)
        XCTAssertEqual(controller.bestEntry(for: 4)?.highestTile, 256)

        XCTAssertFalse(controller.recordRun(boardSize: 4, score: 1800, highestTile: 128))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 2400)
        XCTAssertEqual(controller.bestEntry(for: 4)?.highestTile, 256)

        store.shouldFail = false
        XCTAssertTrue(controller.recordRun(boardSize: 4, score: 3600, highestTile: 512))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.bestEntry(for: 4)?.bestScore, 3600)
        XCTAssertEqual(controller.bestEntry(for: 4)?.highestTile, 512)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilityStrings() {
        let empty = PersonalBestArchiveCardView(snapshot: PersonalBestArchiveSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        XCTAssertEqual(empty.accessibilitySummary, "No personal best records yet")

        let entry4 = PersonalBestEntry(boardSize: 4, bestScore: 3000, highestTile: 256)
        let single = PersonalBestArchiveCardView(snapshot: PersonalBestArchiveSnapshot(entriesBySize: [4: entry4]))
        XCTAssertEqual(single.visualState, .recorded)
        XCTAssertEqual(single.accessibilitySummary, "Personal bests saved for 1 board size, top score 3000")

        let entry5 = PersonalBestEntry(boardSize: 5, bestScore: 6000, highestTile: 512)
        let multi = PersonalBestArchiveCardView(snapshot: PersonalBestArchiveSnapshot(entriesBySize: [4: entry4, 5: entry5]))
        XCTAssertEqual(multi.accessibilitySummary, "Personal bests saved for 2 board sizes, top score 6000")
    }
    #endif
}
