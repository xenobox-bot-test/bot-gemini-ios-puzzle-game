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

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertNil(defaults.data(forKey: key))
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
