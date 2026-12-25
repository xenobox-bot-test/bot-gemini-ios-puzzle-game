import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class PuzzleSettingsVisualTests: XCTestCase {
    func testStatusBadgeReflectsDefaultAndCustomizedSettings() {
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(view.settingsStatusBadgeText, "Default")
        XCTAssertEqual(view.statusBadgeAccentColor, .secondary)

        viewModel.send(.selectTheme(.dark))
        XCTAssertEqual(view.settingsStatusBadgeText, "Customized")
        XCTAssertEqual(view.statusBadgeAccentColor, .accentColor)

        viewModel.send(.resetDefaults)
        XCTAssertEqual(view.settingsStatusBadgeText, "Default")
        XCTAssertEqual(view.statusBadgeAccentColor, .secondary)
    }

    func testSettingsIconsUpdateWhenTogglesChange() {
        let defaults = PuzzleSettings()
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(view.soundSystemImage, defaults.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
        XCTAssertEqual(view.hapticsSystemImage, defaults.hapticsEnabled ? "iphone.radiowaves.left.and.right" : "iphone")
        XCTAssertEqual(view.reducedMotionSystemImage, defaults.reducedMotion ? "tortoise.fill" : "figure.walk")
        XCTAssertEqual(view.moveHintsSystemImage, defaults.showMoveHints ? "lightbulb.fill" : "lightbulb.slash")
        XCTAssertEqual(view.themeSystemImage, "paintpalette.fill")

        viewModel.send(.toggleSound)
        viewModel.send(.toggleHaptics)
        viewModel.send(.toggleReducedMotion)
        viewModel.send(.toggleMoveHints)

        XCTAssertEqual(view.soundSystemImage, defaults.soundEnabled ? "speaker.slash.fill" : "speaker.wave.2.fill")
        XCTAssertEqual(view.hapticsSystemImage, defaults.hapticsEnabled ? "iphone" : "iphone.radiowaves.left.and.right")
        XCTAssertEqual(view.reducedMotionSystemImage, defaults.reducedMotion ? "figure.walk" : "tortoise.fill")
        XCTAssertEqual(view.moveHintsSystemImage, defaults.showMoveHints ? "lightbulb.slash" : "lightbulb.fill")
    }

    func testStatusBadgeAccessibilityLabelReflectsState() {
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(view.settingsStatusBadgeAccessibilityLabel, "Settings status: Default")

        viewModel.send(.toggleMoveHints)
        XCTAssertEqual(view.settingsStatusBadgeAccessibilityLabel, "Settings status: Customized")

        viewModel.send(.resetDefaults)
        XCTAssertEqual(view.settingsStatusBadgeAccessibilityLabel, "Settings status: Default")
    }
}
#endif
