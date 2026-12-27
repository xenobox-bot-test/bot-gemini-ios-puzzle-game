import Foundation
import XCTest
@testable import PuzzleGameCore

final class UndoSafetyReminderTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.undo.safety.reminder.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testThresholdReminderToggleAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.undo_safety_reminder.v1"
        let store = UserDefaultsUndoSafetyReminderStore(userDefaults: defaults, key: key)
        let controller = UndoSafetyReminderController(store: store)

        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.minimumCleanMoves, 10)
        XCTAssertFalse(controller.shouldPromptBeforeUndo(cleanMoveStreak: 9))
        XCTAssertTrue(controller.shouldPromptBeforeUndo(cleanMoveStreak: 10))

        XCTAssertTrue(controller.recordReminderShown(forCleanMoveStreak: 10))
        XCTAssertEqual(controller.snapshot.remindersShownCount, 1)
        XCTAssertFalse(controller.shouldPromptBeforeUndo(cleanMoveStreak: 10))
        XCTAssertTrue(controller.shouldPromptBeforeUndo(cleanMoveStreak: 12))

        XCTAssertTrue(controller.selectThreshold(15))
        XCTAssertFalse(controller.shouldPromptBeforeUndo(cleanMoveStreak: 12))
        XCTAssertTrue(controller.shouldPromptBeforeUndo(cleanMoveStreak: 15))

        let reloaded = UndoSafetyReminderController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.minimumCleanMoves, 15)
        XCTAssertEqual(reloaded.snapshot.remindersShownCount, 1)

        XCTAssertTrue(reloaded.setEnabled(false))
        XCTAssertFalse(reloaded.shouldPromptBeforeUndo(cleanMoveStreak: 20))

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEnabled)
        XCTAssertEqual(reloaded.snapshot.minimumCleanMoves, 10)
        XCTAssertEqual(reloaded.snapshot.remindersShownCount, 0)
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataAndInvalidThresholdGuards() {
        let defaults = makeIsolatedDefaults()
        let key = "test.undo_safety_reminder.corrupt.v1"
        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"minimumCleanMoves":99,"remindersShownCount":0,"lastAcknowledgedStreak":0}"#.utf8)
        ]

        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let store = UserDefaultsUndoSafetyReminderStore(userDefaults: defaults, key: key)
            let controller = UndoSafetyReminderController(store: store)
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertFalse(controller.setEnabled(false))
            XCTAssertFalse(controller.selectThreshold(20))
            XCTAssertFalse(controller.recordReminderShown(forCleanMoveStreak: 20))
            XCTAssertFalse(controller.shouldPromptBeforeUndo(cleanMoveStreak: 20))
            XCTAssertEqual(controller.lastError, .corruptedData)
            XCTAssertEqual(defaults.data(forKey: key), payload)

            controller.reset()
            XCTAssertNil(controller.lastError)
            XCTAssertFalse(controller.selectThreshold(99))
            XCTAssertEqual(controller.lastError, .invalidThreshold)
        }
    }

    func testNoOpUpdatesSkipSaveAndPreserveLastError() {
        final class CountingUndoSafetyReminderStore: UndoSafetyReminderStore {
            var stored = UndoSafetyReminderSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> UndoSafetyReminderSnapshot {
                stored
            }

            func save(_ snapshot: UndoSafetyReminderSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = UndoSafetyReminderSnapshot()
                saveError = nil
            }
        }

        let store = CountingUndoSafetyReminderStore()
        let controller = UndoSafetyReminderController(store: store)
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.selectThreshold(10))
        XCTAssertFalse(controller.recordReminderShown(forCleanMoveStreak: 5))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = UndoSafetyReminderError.saveFailed
        XCTAssertFalse(controller.selectThreshold(20))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.selectThreshold(10))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectThreshold(20))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        var toggled = false
        var selected: Int?
        let active = UndoSafetyReminderCardView(
            snapshot: UndoSafetyReminderSnapshot(isEnabled: true, minimumCleanMoves: 15, remindersShownCount: 2),
            onToggleEnabled: { toggled = true },
            onSelectThreshold: { selected = $0 }
        )
        XCTAssertEqual(active.visualState, .active)
        XCTAssertTrue(active.accessibilitySummary.contains("15 clean moves"))
        active.onToggleEnabled?()
        active.onSelectThreshold?(20)
        XCTAssertTrue(toggled)
        XCTAssertEqual(selected, 20)
        _ = active.body

        let muted = UndoSafetyReminderCardView(snapshot: UndoSafetyReminderSnapshot(isEnabled: false))
        XCTAssertEqual(muted.visualState, .muted)
        XCTAssertEqual(muted.accessibilitySummary, "Undo safety reminder disabled")
        _ = muted.body

        let banner = UndoSafetyReminderErrorBannerView(error: .corruptedData, onReset: {})
        _ = banner.body
    }
    #endif
}
