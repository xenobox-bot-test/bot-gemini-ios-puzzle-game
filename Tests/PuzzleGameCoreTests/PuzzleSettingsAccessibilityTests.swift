import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsAccessibilityTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDefaultSettingsAccessibilityLabelsAndSummary() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(view.soundToggleAccessibilityLabel, "Sound enabled")
        XCTAssertEqual(view.hapticsToggleAccessibilityLabel, "Haptics enabled")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityLabel, "Reduced motion disabled")
        XCTAssertEqual(view.themePickerAccessibilityLabel, "Theme: classic")
        XCTAssertEqual(view.resetDefaultsButtonAccessibilityLabel, "Reset settings to defaults")
        XCTAssertEqual(view.resetDailyStatsButtonAccessibilityLabel, "Reset daily challenge stats")
        XCTAssertEqual(
            view.settingsAccessibilitySummary,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic"
        )
        _ = view.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilityLabelsUpdateAfterSettingsActionsAndReset() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(
            viewModel: viewModel,
            dailyBadgeSummary: DailyChallengeBadgeSummary(
                activeStreak: 2,
                longestStreak: 4,
                totalCompletedDays: 5,
                highestDailyScore: 1024,
                isCompletedToday: true
            ),
            onResetDailyStats: {}
        )

        viewModel.send(.toggleSound)
        viewModel.send(.toggleHaptics)
        viewModel.send(.toggleReducedMotion)
        viewModel.send(.selectTheme(.dark))

        XCTAssertEqual(view.soundToggleAccessibilityLabel, "Sound disabled")
        XCTAssertEqual(view.hapticsToggleAccessibilityLabel, "Haptics disabled")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityLabel, "Reduced motion enabled")
        XCTAssertEqual(view.themePickerAccessibilityLabel, "Theme: dark")
        XCTAssertEqual(
            view.settingsAccessibilitySummary,
            "Sound disabled, Haptics disabled, Reduced motion enabled, Theme: dark"
        )
        _ = view.body

        viewModel.send(.resetDefaults)

        XCTAssertEqual(view.soundToggleAccessibilityLabel, "Sound enabled")
        XCTAssertEqual(view.hapticsToggleAccessibilityLabel, "Haptics enabled")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityLabel, "Reduced motion disabled")
        XCTAssertEqual(view.themePickerAccessibilityLabel, "Theme: classic")
        XCTAssertEqual(
            view.settingsAccessibilitySummary,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testThemePickerAccessibilityLabelCoversAllThemes() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        for theme in PuzzleTheme.allCases {
            viewModel.send(.selectTheme(theme))
            XCTAssertEqual(view.themePickerAccessibilityLabel, "Theme: \(theme.rawValue)")
            _ = view.body
        }
    }
    @available(macOS 11.0, iOS 14.0, *)
    func testThemePreviewSwatchesAndCanResetDefaultsTrackSettingsState() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertFalse(view.canResetDefaults)
        XCTAssertEqual(view.themePreviewValues, [2, 4, 8, 16, 2048])
        XCTAssertEqual(view.themePreviewAccessibilityLabel, "Theme preview: classic")

        viewModel.send(.selectTheme(.dark))
        XCTAssertTrue(view.canResetDefaults)
        XCTAssertEqual(view.themePreviewAccessibilityLabel, "Theme preview: dark")

        viewModel.send(.resetDefaults)
        XCTAssertFalse(view.canResetDefaults)
        XCTAssertEqual(view.themePreviewAccessibilityLabel, "Theme preview: classic")
        _ = view.body
    }
    @available(macOS 11.0, iOS 14.0, *)
    func testCanResetDefaultsAndAccessibilityValueReactToEverySetting() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertFalse(view.canResetDefaults)
        XCTAssertEqual(view.resetDefaultsButtonAccessibilityValue, "Already at defaults")

        let actions: [PuzzleSettingsAction] = [
            .toggleSound,
            .toggleHaptics,
            .toggleReducedMotion,
            .toggleMoveHints,
            .selectTheme(.highContrast),
        ]

        for action in actions {
            viewModel.send(action)
            XCTAssertTrue(view.canResetDefaults)
            XCTAssertEqual(view.resetDefaultsButtonAccessibilityValue, "Custom settings active")
            viewModel.send(.resetDefaults)
            XCTAssertFalse(view.canResetDefaults)
            XCTAssertEqual(view.resetDefaultsButtonAccessibilityValue, "Already at defaults")
        }
    }
    #endif
}
