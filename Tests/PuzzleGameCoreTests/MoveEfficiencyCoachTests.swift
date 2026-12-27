import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveEfficiencyCoachTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.move.efficiency.coach.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordRunTiersTargetHitsAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_efficiency_coach.v1"
        let store = UserDefaultsMoveEfficiencyCoachStore(userDefaults: defaults, key: key)
        let controller = MoveEfficiencyCoachController(store: store)

        XCTAssertEqual(controller.snapshot.targetPercent, 55)
        XCTAssertEqual(controller.snapshot.currentTier, .warmingUp)

        XCTAssertTrue(controller.recordRun(moves: 100, merges: 45))
        XCTAssertEqual(controller.snapshot.lastRunPercent, 45)
        XCTAssertEqual(controller.snapshot.targetHitsCount, 0)
        XCTAssertEqual(controller.snapshot.currentTier, .warmingUp)

        XCTAssertTrue(controller.recordRun(moves: 100, merges: 72))
        XCTAssertEqual(controller.snapshot.bestPercent, 72)
        XCTAssertEqual(controller.snapshot.targetHitsCount, 1)
        XCTAssertEqual(controller.snapshot.currentTier, .sharp)

        XCTAssertTrue(controller.selectTargetPercent(70))
        XCTAssertTrue(controller.recordRun(moves: 20, merges: 18))
        XCTAssertEqual(controller.snapshot.bestPercent, 90)
        XCTAssertEqual(controller.snapshot.targetHitsCount, 2)
        XCTAssertEqual(controller.snapshot.currentTier, .master)

        let reloaded = MoveEfficiencyCoachController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, MoveEfficiencyCoachSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidInputGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_efficiency_coach.corrupt.v1"
        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"targetPercent":99,"bestPercent":0,"lastRunPercent":0,"runsEvaluated":0,"targetHitsCount":0}"#.utf8)
        ]

        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let store = UserDefaultsMoveEfficiencyCoachStore(userDefaults: defaults, key: key)
            let controller = MoveEfficiencyCoachController(store: store)
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertFalse(controller.selectTargetPercent(70))
            XCTAssertFalse(controller.recordRun(moves: 10, merges: 5))
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertEqual(defaults.data(forKey: key), payload)

            controller.reset()
            XCTAssertNil(controller.lastError)
            XCTAssertFalse(controller.selectTargetPercent(60))
            XCTAssertEqual(controller.lastError, .invalidTarget)
            XCTAssertFalse(controller.recordRun(moves: 0, merges: 0))
            XCTAssertEqual(controller.lastError, .invalidRunMetrics)
            XCTAssertFalse(controller.recordRun(moves: 5, merges: 6))
            XCTAssertEqual(controller.lastError, .invalidRunMetrics)
        }
    }

    func testNoOpTargetSelectionSkipsSaveAndPreservesLastError() {
        final class CountingMoveEfficiencyCoachStore: MoveEfficiencyCoachStore {
            var stored = MoveEfficiencyCoachSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> MoveEfficiencyCoachSnapshot {
                stored
            }

            func save(_ snapshot: MoveEfficiencyCoachSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = MoveEfficiencyCoachSnapshot()
                saveError = nil
            }
        }

        let store = CountingMoveEfficiencyCoachStore()
        let controller = MoveEfficiencyCoachController(store: store)
        XCTAssertFalse(controller.selectTargetPercent(55))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = MoveEfficiencyCoachError.saveFailed
        XCTAssertFalse(controller.selectTargetPercent(70))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.selectTargetPercent(55))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectTargetPercent(70))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        var selected: Int?
        let card = MoveEfficiencyCoachCardView(
            snapshot: MoveEfficiencyCoachSnapshot(targetPercent: 70, bestPercent: 75, lastRunPercent: 75, runsEvaluated: 3, targetHitsCount: 2),
            onSelectTarget: { selected = $0 }
        )
        XCTAssertTrue(card.accessibilitySummary.contains("Sharp"))
        card.onSelectTarget?(85)
        XCTAssertEqual(selected, 85)
        _ = card.body

        let banner = MoveEfficiencyCoachErrorBannerView(error: .invalidRunMetrics, onReset: {})
        _ = banner.body
    }
    #endif
}
