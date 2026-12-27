import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardEmptySpaceAlertTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.empty.space.alert.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testEvaluateAlertsThresholdResetAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_empty_space_alert.v1"
        let store = UserDefaultsBoardEmptySpaceAlertStore(userDefaults: defaults, key: key)
        let controller = BoardEmptySpaceAlertController(store: store)

        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.warningThreshold, 2)
        XCTAssertFalse(controller.evaluate(emptyCells: 4))
        XCTAssertTrue(controller.evaluate(emptyCells: 2))
        XCTAssertEqual(controller.snapshot.alertsTriggeredCount, 1)
        XCTAssertFalse(controller.evaluate(emptyCells: 2))
        XCTAssertTrue(controller.evaluate(emptyCells: 1))
        XCTAssertEqual(controller.snapshot.alertsTriggeredCount, 2)

        XCTAssertFalse(controller.evaluate(emptyCells: 5))
        XCTAssertNil(controller.snapshot.acknowledgedEmptyCount)
        XCTAssertTrue(controller.evaluate(emptyCells: 2))
        XCTAssertEqual(controller.snapshot.alertsTriggeredCount, 3)

        let reloaded = BoardEmptySpaceAlertController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.alertsTriggeredCount, 3)

        XCTAssertTrue(reloaded.selectThreshold(3))
        XCTAssertTrue(reloaded.setEnabled(false))
        XCTAssertFalse(reloaded.evaluate(emptyCells: 1))

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, BoardEmptySpaceAlertSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidInputGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_empty_space_alert.corrupt.v1"
        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"warningThreshold":9,"alertsTriggeredCount":0}"#.utf8)
        ]

        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let store = UserDefaultsBoardEmptySpaceAlertStore(userDefaults: defaults, key: key)
            let controller = BoardEmptySpaceAlertController(store: store)
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertFalse(controller.setEnabled(false))
            XCTAssertFalse(controller.selectThreshold(3))
            XCTAssertFalse(controller.evaluate(emptyCells: 1))
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertEqual(defaults.data(forKey: key), payload)

            controller.reset()
            XCTAssertNil(controller.lastError)
            XCTAssertFalse(controller.selectThreshold(0))
            XCTAssertEqual(controller.lastError, .invalidThreshold)
            XCTAssertFalse(controller.evaluate(emptyCells: -1))
            XCTAssertEqual(controller.lastError, .invalidEmptyCellCount)
        }
    }

    func testNoOpUpdatesSkipSaveAndPreserveLastError() {
        final class CountingStore: BoardEmptySpaceAlertStore {
            var stored = BoardEmptySpaceAlertSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> BoardEmptySpaceAlertSnapshot {
                stored
            }

            func save(_ snapshot: BoardEmptySpaceAlertSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = BoardEmptySpaceAlertSnapshot()
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = BoardEmptySpaceAlertController(store: store)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.selectThreshold(2))
        XCTAssertFalse(controller.evaluate(emptyCells: 5))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = BoardEmptySpaceAlertError.saveFailed
        XCTAssertFalse(controller.selectThreshold(4))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.selectThreshold(2))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectThreshold(4))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        var toggled = false
        var selected: Int?
        let active = BoardEmptySpaceAlertCardView(
            snapshot: BoardEmptySpaceAlertSnapshot(isEnabled: true, warningThreshold: 3, alertsTriggeredCount: 2),
            onToggleEnabled: { toggled = true },
            onSelectThreshold: { selected = $0 }
        )
        XCTAssertEqual(active.visualState, .active)
        XCTAssertTrue(active.accessibilitySummary.contains("3 or fewer"))
        active.onToggleEnabled?()
        active.onSelectThreshold?(1)
        XCTAssertTrue(toggled)
        XCTAssertEqual(selected, 1)
        _ = active.body

        let muted = BoardEmptySpaceAlertCardView(snapshot: BoardEmptySpaceAlertSnapshot(isEnabled: false))
        XCTAssertEqual(muted.visualState, .muted)
        _ = muted.body

        let banner = BoardEmptySpaceAlertErrorBannerView(error: .saveFailed, onReset: {})
        _ = banner.body
    }
    #endif
}
