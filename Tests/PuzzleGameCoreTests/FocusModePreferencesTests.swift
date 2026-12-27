import Foundation
import XCTest
@testable import PuzzleGameCore

final class FocusModePreferencesTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.focus.mode.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testSelectPresetTogglePersistAndReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.focus_mode.v1"
        let store = UserDefaultsFocusModeStore(userDefaults: defaults, key: key)
        let controller = FocusModeController(store: store)

        XCTAssertEqual(controller.snapshot.preset, .standard)
        XCTAssertFalse(controller.snapshot.isAnyDistractionHidden)

        XCTAssertTrue(controller.selectPreset(.zen))
        XCTAssertTrue(controller.snapshot.hideScoreDuringRun)
        XCTAssertTrue(controller.snapshot.hideTimerDuringRun)
        XCTAssertTrue(controller.snapshot.dimBackgroundChrome)

        XCTAssertTrue(controller.toggleHideTimer())
        XCTAssertFalse(controller.snapshot.hideTimerDuringRun)

        let reloaded = FocusModeController(store: store)
        XCTAssertEqual(reloaded.snapshot.preset, .zen)
        XCTAssertTrue(reloaded.snapshot.hideScoreDuringRun)
        XCTAssertFalse(reloaded.snapshot.hideTimerDuringRun)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.preset, .standard)
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataErrorAndRecovery() {
        let defaults = makeIsolatedDefaults()
        let key = "test.focus_mode.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsFocusModeStore(userDefaults: defaults, key: key)
        let controller = FocusModeController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreset(.zen))
        XCTAssertFalse(controller.toggleHideScore())
        XCTAssertFalse(controller.toggleHideTimer())
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertNil(defaults.data(forKey: key))
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveFocusModeStore: FocusModeStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = FocusModeError.saveFailed
            private let snapshot = FocusModeSnapshot()

            func load() throws -> FocusModeSnapshot {
                snapshot
            }

            func save(_ snapshot: FocusModeSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveFocusModeStore()
        let controller = FocusModeController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectPreset(.zen))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "FocusModePreferencesTests", code: 1)
        XCTAssertFalse(controller.toggleHideScore())
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        XCTAssertFalse(controller.toggleHideTimer())
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, FocusModeSnapshot())
    }

    func testNoOpSelectPresetSkipsSaveAndPreservesLastError() {
        final class CountingFocusModeStore: FocusModeStore {
            var stored = FocusModeSnapshot()
            var saveCount = 0
            var shouldThrowOnSave = false

            func load() throws -> FocusModeSnapshot {
                stored
            }

            func save(_ snapshot: FocusModeSnapshot) throws {
                saveCount += 1
                if shouldThrowOnSave {
                    throw FocusModeError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = FocusModeSnapshot()
                shouldThrowOnSave = false
            }
        }

        let store = CountingFocusModeStore()
        let controller = FocusModeController(store: store)
        XCTAssertFalse(controller.selectPreset(.standard))
        XCTAssertEqual(store.saveCount, 0)

        store.shouldThrowOnSave = true
        XCTAssertFalse(controller.selectPreset(.zen))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCount, 1)

        store.shouldThrowOnSave = false
        XCTAssertFalse(controller.selectPreset(.standard))
        XCTAssertEqual(store.saveCount, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectPreset(.zen))
        XCTAssertEqual(store.saveCount, 2)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.toggleHideTimer())
        XCTAssertEqual(store.saveCount, 3)
        XCTAssertTrue(controller.selectPreset(.zen))
        XCTAssertEqual(store.saveCount, 4)
        XCTAssertTrue(controller.snapshot.hideTimerDuringRun)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let standard = FocusModeCardView(snapshot: .forPreset(.standard))
        XCTAssertEqual(standard.visualState, .standard)
        XCTAssertEqual(standard.accessibilitySummary, "Focus mode standard, all overlays visible")

        let zen = FocusModeCardView(snapshot: .forPreset(.zen))
        XCTAssertEqual(zen.visualState, .focused)
        XCTAssertEqual(zen.accessibilitySummary, "Focus mode Zen active")
    }
    #endif
}
