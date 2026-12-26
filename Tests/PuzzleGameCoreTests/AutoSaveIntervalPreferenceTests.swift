import Foundation
import XCTest
@testable import PuzzleGameCore

final class AutoSaveIntervalPreferenceTests: XCTestCase {
    func testIntervalsSnapshotAndControllerTransitions() {
        XCTAssertEqual(AutoSaveIntervalOption.everyMove.intervalSeconds, 0)
        XCTAssertEqual(AutoSaveIntervalOption.every5Seconds.intervalSeconds, 5)
        XCTAssertEqual(AutoSaveIntervalOption.every15Seconds.intervalSeconds, 15)
        XCTAssertNil(AutoSaveIntervalOption.manual.intervalSeconds)

        let controller = AutoSaveIntervalPreferenceController()
        XCTAssertEqual(controller.snapshot, AutoSaveIntervalPreferenceSnapshot())
        XCTAssertFalse(controller.selectInterval(.everyMove))
        XCTAssertFalse(controller.setSaveOnBackground(true))

        XCTAssertTrue(controller.selectInterval(.every15Seconds))
        XCTAssertEqual(controller.snapshot.statusLabel, "Auto-save: Every 15s")
        XCTAssertTrue(controller.selectInterval(.manual))
        XCTAssertEqual(controller.snapshot.statusLabel, "Manual (save on exit)")
        XCTAssertTrue(controller.setSaveOnBackground(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Manual save only")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "AutoSaveIntervalPreferenceTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.auto_save_interval_preference.v1"

        let store = UserDefaultsAutoSaveIntervalPreferenceStore(userDefaults: defaults, key: key)
        let controller = AutoSaveIntervalPreferenceController(store: store)
        XCTAssertTrue(controller.selectInterval(.every5Seconds))
        XCTAssertTrue(controller.setSaveOnBackground(false))

        let reloaded = AutoSaveIntervalPreferenceController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.interval, .every5Seconds)
        XCTAssertFalse(reloaded.snapshot.saveOnBackground)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"interval":"hourly","saveOnBackground":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = AutoSaveIntervalPreferenceController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectInterval(.manual))
            XCTAssertFalse(corrupted.setSaveOnBackground(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, AutoSaveIntervalPreferenceSnapshot())
        }
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveAutoSaveIntervalPreferenceStore: AutoSaveIntervalPreferenceStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = AutoSaveIntervalPreferenceError.saveFailed
            private let snapshot = AutoSaveIntervalPreferenceSnapshot()

            func load() throws -> AutoSaveIntervalPreferenceSnapshot {
                snapshot
            }

            func save(_ snapshot: AutoSaveIntervalPreferenceSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveAutoSaveIntervalPreferenceStore()
        let controller = AutoSaveIntervalPreferenceController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectInterval(.every15Seconds))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "AutoSaveIntervalPreferenceTests", code: 1)
        XCTAssertFalse(controller.setSaveOnBackground(false))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, AutoSaveIntervalPreferenceSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let autoCard = AutoSaveIntervalPreferenceCardView(snapshot: AutoSaveIntervalPreferenceSnapshot())
        XCTAssertEqual(autoCard.visualState, .automatic)
        _ = autoCard.body

        var selectedInterval: AutoSaveIntervalOption?
        var toggledBg = false
        let manualCard = AutoSaveIntervalPreferenceCardView(
            snapshot: AutoSaveIntervalPreferenceSnapshot(interval: .manual, saveOnBackground: false),
            onSelectInterval: { selectedInterval = $0 },
            onToggleSaveOnBackground: { toggledBg = true }
        )
        XCTAssertEqual(manualCard.visualState, .manual)
        XCTAssertTrue(manualCard.accessibilitySummary.contains("Does not save on background"))
        manualCard.onSelectInterval?(.every5Seconds)
        manualCard.onToggleSaveOnBackground?()
        XCTAssertEqual(selectedInterval, .every5Seconds)
        XCTAssertTrue(toggledBg)
        _ = manualCard.body

        let errorBanner = AutoSaveIntervalPreferenceErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
