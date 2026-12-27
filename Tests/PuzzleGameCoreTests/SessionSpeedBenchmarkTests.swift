import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionSpeedBenchmarkTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.session.speed.benchmark.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordBestTieBreakClearAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_speed_benchmark.v1"
        let store = UserDefaultsSessionSpeedBenchmarkStore(userDefaults: defaults, key: key)
        let controller = SessionSpeedBenchmarkController(store: store)

        XCTAssertTrue(controller.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: 185, moveCount: 300))
        XCTAssertEqual(controller.snapshot.bestRecord(for: 2048)?.formattedDuration, "3:05")
        XCTAssertFalse(controller.recordSession(id: "r2", targetTile: 2048, elapsedSeconds: 200, moveCount: 250))
        XCTAssertTrue(controller.recordSession(id: "r3", targetTile: 2048, elapsedSeconds: 185, moveCount: 280))
        XCTAssertEqual(controller.snapshot.bestRecord(for: 2048)?.id, "r3")
        XCTAssertTrue(controller.recordSession(id: "r4", targetTile: 1024, elapsedSeconds: 90, moveCount: 150))
        XCTAssertEqual(controller.snapshot.sortedTargets, [1024, 2048])

        let reloaded = SessionSpeedBenchmarkController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.clearTarget(1024))
        XCTAssertEqual(reloaded.snapshot.sortedTargets, [2048])

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationDuplicateIDAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.session_speed_benchmark.corrupt.v1"
        let broken = Data("bad-json".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsSessionSpeedBenchmarkStore(userDefaults: defaults, key: key)
        let controller = SessionSpeedBenchmarkController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: 120, moveCount: 200))
        XCTAssertFalse(controller.clearTarget(2048))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let duplicateSnapshot = SessionSpeedBenchmarkSnapshot(bestByTargetTile: [
            1024: SessionSpeedBenchmarkRecord(id: "dup", targetTile: 1024, elapsedSeconds: 60, moveCount: 100),
            2048: SessionSpeedBenchmarkRecord(id: "dup", targetTile: 2048, elapsedSeconds: 120, moveCount: 200)
        ])
        let duplicateData = try JSONEncoder().encode(duplicateSnapshot)
        defaults.set(duplicateData, forKey: key)
        let duplicateController = SessionSpeedBenchmarkController(store: store)
        XCTAssertEqual(duplicateController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), duplicateData)

        duplicateController.reset()
        XCTAssertNil(duplicateController.lastError)
        XCTAssertFalse(duplicateController.recordSession(id: "r1", targetTile: 300, elapsedSeconds: 60, moveCount: 100))
        XCTAssertEqual(duplicateController.lastError, .invalidTargetTile)
        XCTAssertFalse(duplicateController.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: .infinity, moveCount: 100))
        XCTAssertEqual(duplicateController.lastError, .invalidDuration)
        XCTAssertFalse(duplicateController.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: 60, moveCount: 0))
        XCTAssertEqual(duplicateController.lastError, .invalidMoveCount)
        XCTAssertTrue(duplicateController.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: 60, moveCount: 100))
        XCTAssertFalse(duplicateController.recordSession(id: "r1", targetTile: 1024, elapsedSeconds: 30, moveCount: 50))
        XCTAssertEqual(duplicateController.lastError, .duplicateID)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: SessionSpeedBenchmarkStore {
            var stored: SessionSpeedBenchmarkSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> SessionSpeedBenchmarkSnapshot? {
                stored
            }

            func save(_ snapshot: SessionSpeedBenchmarkSnapshot) throws {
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
        let controller = SessionSpeedBenchmarkController(store: store)
        XCTAssertTrue(controller.recordSession(id: "r1", targetTile: 2048, elapsedSeconds: 120, moveCount: 200))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = SessionSpeedBenchmarkError.saveFailed
        XCTAssertFalse(controller.recordSession(id: "r2", targetTile: 2048, elapsedSeconds: 110, moveCount: 180))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.recordSession(id: "r3", targetTile: 2048, elapsedSeconds: 150, moveCount: 220))
        XCTAssertFalse(controller.clearTarget(1024))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.recordSession(id: "r4", targetTile: 2048, elapsedSeconds: 100, moveCount: 170))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = SessionSpeedBenchmarkCardView(snapshot: SessionSpeedBenchmarkSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        let populated = SessionSpeedBenchmarkCardView(snapshot: SessionSpeedBenchmarkSnapshot(bestByTargetTile: [
            2048: SessionSpeedBenchmarkRecord(id: "r1", targetTile: 2048, elapsedSeconds: 125, moveCount: 210)
        ]))
        XCTAssertEqual(populated.visualState, .populated)
        _ = populated.body

        let banner = SessionSpeedBenchmarkErrorBannerView(error: .invalidDuration, onReset: {})
        _ = banner.body
    }
    #endif
}
