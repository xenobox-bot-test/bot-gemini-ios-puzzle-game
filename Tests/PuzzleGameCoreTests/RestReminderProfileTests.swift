import Foundation
import XCTest
@testable import PuzzleGameCore

final class RestReminderProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.rest.reminder.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testEnableIntervalBreakPersistAndReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.rest_reminder.v1"
        let store = UserDefaultsRestReminderStore(userDefaults: defaults, key: key)
        let controller = RestReminderController(store: store)

        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertTrue(controller.selectInterval(.fifteenMinutes))
        XCTAssertTrue(controller.recordPlayDuration(900))
        XCTAssertTrue(controller.snapshot.isReminderDue)

        let reloaded = RestReminderController(store: store)
        XCTAssertTrue(reloaded.snapshot.isReminderDue)
        XCTAssertTrue(reloaded.acknowledgeBreak())
        XCTAssertFalse(reloaded.snapshot.isReminderDue)
        XCTAssertEqual(reloaded.snapshot.breaksTaken, 1)

        reloaded.reset()
        XCTAssertFalse(reloaded.snapshot.isEnabled)
        XCTAssertEqual(reloaded.snapshot.breaksTaken, 0)
        XCTAssertNil(reloaded.lastError)
    }

    func testInvalidDurationAndCorruptedDataErrors() {
        let defaults = makeIsolatedDefaults()
        let key = "test.rest_reminder.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsRestReminderStore(userDefaults: defaults, key: key)
        let controller = RestReminderController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertFalse(controller.recordPlayDuration(0))
        XCTAssertEqual(controller.lastError, .invalidDuration)

        controller.reset()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingRestReminderStore: RestReminderStore {
            var stored = RestReminderSnapshot()
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> RestReminderSnapshot {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: RestReminderSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = RestReminderSnapshot()
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingRestReminderStore()
        corruptedStore.loadError = RestReminderError.corruptedData
        let corruptedController = RestReminderController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertFalse(corruptedController.setEnabled(true))
        XCTAssertFalse(corruptedController.selectInterval(.fifteenMinutes))
        XCTAssertFalse(corruptedController.recordPlayDuration(300))
        XCTAssertFalse(corruptedController.acknowledgeBreak())
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.snapshot, RestReminderSnapshot())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        XCTAssertTrue(corruptedController.setEnabled(true))
        XCTAssertEqual(corruptedStore.saveCalls, 1)

        let saveFailStore = FailingRestReminderStore()
        let saveFailController = RestReminderController(store: saveFailStore)
        XCTAssertTrue(saveFailController.setEnabled(true))
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = RestReminderError.saveFailed
        XCTAssertFalse(saveFailController.selectInterval(.sixtyMinutes))
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpSetEnabledAndSelectIntervalSkipSaveAndPreserveLastError() {
        final class CountingRestReminderStore: RestReminderStore {
            var stored = RestReminderSnapshot()
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> RestReminderSnapshot {
                stored
            }

            func save(_ snapshot: RestReminderSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = RestReminderSnapshot()
                saveError = nil
            }
        }

        let store = CountingRestReminderStore()
        let controller = RestReminderController(store: store)
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertFalse(controller.selectInterval(.thirtyMinutes))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = RestReminderError.saveFailed
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertFalse(controller.selectInterval(.thirtyMinutes))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let off = RestReminderCardView(snapshot: RestReminderSnapshot())
        XCTAssertEqual(off.visualState, .off)
        XCTAssertEqual(off.accessibilitySummary, "Rest reminder off")

        let tracking = RestReminderCardView(
            snapshot: RestReminderSnapshot(isEnabled: true, interval: .thirtyMinutes, continuousPlaySeconds: 300, breaksTaken: 1)
        )
        XCTAssertEqual(tracking.visualState, .tracking)
        XCTAssertTrue(tracking.accessibilitySummary.contains("every 30m"))

        let due = RestReminderCardView(
            snapshot: RestReminderSnapshot(isEnabled: true, interval: .fifteenMinutes, continuousPlaySeconds: 1000)
        )
        XCTAssertEqual(due.visualState, .due)
        XCTAssertTrue(due.accessibilitySummary.contains("short break"))
    }
    #endif
}
