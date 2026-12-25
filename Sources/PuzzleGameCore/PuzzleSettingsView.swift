#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleSettingsViewModel: ObservableObject {
    @Published public private(set) var settings: PuzzleSettings
    @Published public private(set) var lastRestoreError: PuzzleSettingsPersistenceError?
    @Published public private(set) var lastSaveError: Error?

    public let controller: PuzzleSettingsController

    public init(controller: PuzzleSettingsController) {
        self.controller = controller
        self.settings = controller.settings
        self.lastRestoreError = controller.lastRestoreError
        self.lastSaveError = controller.lastSaveError
    }

    public func send(_ action: PuzzleSettingsAction) {
        settings = controller.dispatch(action)
        lastRestoreError = controller.lastRestoreError
        lastSaveError = controller.lastSaveError
    }

    public func toggleMoveHints() {
        send(.toggleMoveHints)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleSettingsView: View {
    @ObservedObject private var viewModel: PuzzleSettingsViewModel
    public let dailyBadgeSummary: DailyChallengeBadgeSummary?
    public let onResetDailyStats: (() -> Void)?

    public init(
        viewModel: PuzzleSettingsViewModel,
        dailyBadgeSummary: DailyChallengeBadgeSummary? = nil,
        onResetDailyStats: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.dailyBadgeSummary = dailyBadgeSummary
        self.onResetDailyStats = onResetDailyStats
    }

    public var activePalette: PuzzleThemePalette {
        PuzzleThemePalette.forTheme(viewModel.settings.theme)
    }

    public var soundToggleAccessibilityLabel: String {
        viewModel.settings.soundEnabled ? "Sound enabled" : "Sound disabled"
    }

    public var hapticsToggleAccessibilityLabel: String {
        viewModel.settings.hapticsEnabled ? "Haptics enabled" : "Haptics disabled"
    }

    public var reducedMotionToggleAccessibilityLabel: String {
        viewModel.settings.reducedMotion ? "Reduced motion enabled" : "Reduced motion disabled"
    }

    public var moveHintsToggleAccessibilityLabel: String {
        viewModel.settings.showMoveHints ? "Move hints enabled" : "Move hints disabled"
    }

    public var themePickerAccessibilityLabel: String {
        "Theme: \(viewModel.settings.theme.rawValue)"
    }

    public var resetDefaultsButtonAccessibilityLabel: String {
        "Reset settings to defaults"
    }

    public var resetDailyStatsButtonAccessibilityLabel: String {
        "Reset daily challenge stats"
    }

    public var soundToggleAccessibilityHint: String {
        viewModel.settings.soundEnabled
            ? "Disables move and merge sound effects"
            : "Enables move and merge sound effects"
    }

    public var hapticsToggleAccessibilityHint: String {
        viewModel.settings.hapticsEnabled
            ? "Disables haptic feedback on moves"
            : "Enables haptic feedback on moves"
    }

    public var reducedMotionToggleAccessibilityHint: String {
        viewModel.settings.reducedMotion
            ? "Restores animated tile transitions"
            : "Minimizes tile transition animations"
    }

    public var moveHintsToggleAccessibilityHint: String {
        viewModel.settings.showMoveHints
            ? "Hides suggested move direction hints"
            : "Shows suggested move direction hints"
    }

    public var themePickerAccessibilityHint: String {
        "Chooses the visual color palette for the board and tiles"
    }

    public var resetDefaultsButtonAccessibilityHint: String {
        "Restores sound, haptics, reduced motion, and theme to defaults"
    }

    public var resetDailyStatsButtonAccessibilityHint: String {
        "Clears saved daily challenge streaks and best scores"
    }

    public var settingsAccessibilitySummary: String {
        "\(soundToggleAccessibilityLabel), \(hapticsToggleAccessibilityLabel), \(reducedMotionToggleAccessibilityLabel), \(themePickerAccessibilityLabel)"
    }

    public var settingsAccessibilitySummaryIncludingMoveHints: String {
        "\(settingsAccessibilitySummary), \(moveHintsToggleAccessibilityLabel)"
    }

    public var canResetDefaults: Bool {
        viewModel.settings != PuzzleSettings()
    }

    public var themePreviewValues: [Int] {
        [2, 4, 8, 16, 2048]
    }

    public var themePreviewAccessibilityLabel: String {
        "Theme preview: \(viewModel.settings.theme.rawValue)"
    }

    public var resetDefaultsButtonAccessibilityValue: String {
        canResetDefaults ? "Custom settings active" : "Already at defaults"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let dailyBadgeSummary {
                DailyChallengeStatsCardView(
                    summary: dailyBadgeSummary,
                    palette: activePalette
                )
            }
            Toggle(
                "Sound",
                isOn: Binding(
                    get: { viewModel.settings.soundEnabled },
                    set: { newValue in
                        if newValue != viewModel.settings.soundEnabled {
                            viewModel.send(.toggleSound)
                        }
                    }
                )
            )
            .accessibilityLabel(soundToggleAccessibilityLabel)
            .accessibilityHint(soundToggleAccessibilityHint)
            Toggle(
                "Haptics",
                isOn: Binding(
                    get: { viewModel.settings.hapticsEnabled },
                    set: { newValue in
                        if newValue != viewModel.settings.hapticsEnabled {
                            viewModel.send(.toggleHaptics)
                        }
                    }
                )
            )
            .accessibilityLabel(hapticsToggleAccessibilityLabel)
            .accessibilityHint(hapticsToggleAccessibilityHint)
            Toggle(
                "Reduced Motion",
                isOn: Binding(
                    get: { viewModel.settings.reducedMotion },
                    set: { newValue in
                        if newValue != viewModel.settings.reducedMotion {
                            viewModel.send(.toggleReducedMotion)
                        }
                    }
                )
            )
            .accessibilityLabel(reducedMotionToggleAccessibilityLabel)
            .accessibilityHint(reducedMotionToggleAccessibilityHint)
            Toggle(
                "Move Hints",
                isOn: Binding(
                    get: { viewModel.settings.showMoveHints },
                    set: { newValue in
                        if newValue != viewModel.settings.showMoveHints {
                            viewModel.send(.toggleMoveHints)
                        }
                    }
                )
            )
            .accessibilityLabel(moveHintsToggleAccessibilityLabel)
            .accessibilityHint(moveHintsToggleAccessibilityHint)
            Picker(
                "Theme",
                selection: Binding(
                    get: { viewModel.settings.theme },
                    set: { viewModel.send(.selectTheme($0)) }
                )
            ) {
                ForEach(PuzzleTheme.allCases, id: \.self) { theme in
                    Text(theme.rawValue).tag(theme)
                }
            }
            .accessibilityLabel(themePickerAccessibilityLabel)
            .accessibilityHint(themePickerAccessibilityHint)
            HStack(spacing: 6) {
                ForEach(themePreviewValues, id: \.self) { value in
                    let style = activePalette.tileStyle(for: value)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(red: style.background.red, green: style.background.green, blue: style.background.blue))
                        .frame(width: 36, height: 32)
                        .overlay(
                            Text(style.displayText)
                                .font(.caption2.weight(.bold))
                                .foregroundColor(Color(red: style.foreground.red, green: style.foreground.green, blue: style.foreground.blue))
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                        )
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(themePreviewAccessibilityLabel)
            Button("Reset Defaults") {
                viewModel.send(.resetDefaults)
            }
            .disabled(!canResetDefaults)
            .accessibilityLabel(resetDefaultsButtonAccessibilityLabel)
            .accessibilityHint(resetDefaultsButtonAccessibilityHint)
            .accessibilityValue(resetDefaultsButtonAccessibilityValue)
            if let onResetDailyStats {
                Button("Reset Daily Stats") {
                    onResetDailyStats()
                }
                .accessibilityLabel(resetDailyStatsButtonAccessibilityLabel)
                .accessibilityHint(resetDailyStatsButtonAccessibilityHint)
            }
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(settingsAccessibilitySummary)
    }
}
#endif
