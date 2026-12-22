import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsAccessibilityHintsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultAccessibilityHintsOnPuzzleSettingsView() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel, onResetDailyStats: {})

        XCTAssertEqual(view.soundToggleAccessibilityHint, "Disables move and merge sound effects")
        XCTAssertEqual(view.hapticsToggleAccessibilityHint, "Disables haptic feedback on moves")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityHint, "Minimizes tile transition animations")
        XCTAssertEqual(
            view.themePickerAccessibilityHint,
            "Chooses the visual color palette for the board and tiles"
        )
        XCTAssertEqual(
            view.resetDefaultsButtonAccessibilityHint,
            "Restores sound, haptics, reduced motion, and theme to defaults"
        )
        XCTAssertEqual(
            view.resetDailyStatsButtonAccessibilityHint,
            "Clears saved daily challenge streaks and best scores"
        )
        _ = view.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testToggleHintsUpdateAndResetToDefaults() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        viewModel.send(.toggleSound)
        viewModel.send(.toggleHaptics)
        viewModel.send(.toggleReducedMotion)

        XCTAssertEqual(view.soundToggleAccessibilityHint, "Enables move and merge sound effects")
        XCTAssertEqual(view.hapticsToggleAccessibilityHint, "Enables haptic feedback on moves")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityHint, "Restores animated tile transitions")
        _ = view.body

        viewModel.send(.resetDefaults)

        XCTAssertEqual(view.soundToggleAccessibilityHint, "Disables move and merge sound effects")
        XCTAssertEqual(view.hapticsToggleAccessibilityHint, "Disables haptic feedback on moves")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityHint, "Minimizes tile transition animations")
    }
    #endif
}
