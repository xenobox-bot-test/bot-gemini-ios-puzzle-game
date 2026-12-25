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
    public let accessibilityMode: TilePaletteMode
    public let contrastPreference: TileLabelContrastPreference?
    public let contrastError: TileLabelContrastError?
    public let onSelectContrastStandard: ((TileContrastStandard) -> Void)?
    public let onToggleContrastAutoBoost: (() -> Void)?
    public let swipeSensitivitySnapshot: SwipeSensitivitySnapshot?
    public let swipeSensitivityError: SwipeSensitivityError?
    public let onSelectSwipeSensitivityPreset: ((SwipeSensitivityPreset) -> Void)?
    public let onToggleSwipeDiagonalTolerance: (() -> Void)?
    public let onResetSwipeSensitivity: (() -> Void)?
    public let onResetDailyStats: (() -> Void)?

    public init(
        viewModel: PuzzleSettingsViewModel,
        dailyBadgeSummary: DailyChallengeBadgeSummary? = nil,
        accessibilityMode: TilePaletteMode = .standard,
        contrastPreference: TileLabelContrastPreference? = nil,
        contrastError: TileLabelContrastError? = nil,
        onSelectContrastStandard: ((TileContrastStandard) -> Void)? = nil,
        onToggleContrastAutoBoost: (() -> Void)? = nil,
        swipeSensitivitySnapshot: SwipeSensitivitySnapshot? = nil,
        swipeSensitivityError: SwipeSensitivityError? = nil,
        onSelectSwipeSensitivityPreset: ((SwipeSensitivityPreset) -> Void)? = nil,
        onToggleSwipeDiagonalTolerance: (() -> Void)? = nil,
        onResetSwipeSensitivity: (() -> Void)? = nil,
        onResetDailyStats: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.dailyBadgeSummary = dailyBadgeSummary
        self.accessibilityMode = accessibilityMode
        self.contrastPreference = contrastPreference
        self.contrastError = contrastError
        self.onSelectContrastStandard = onSelectContrastStandard
        self.onToggleContrastAutoBoost = onToggleContrastAutoBoost
        self.swipeSensitivitySnapshot = swipeSensitivitySnapshot
        self.swipeSensitivityError = swipeSensitivityError
        self.onSelectSwipeSensitivityPreset = onSelectSwipeSensitivityPreset
        self.onToggleSwipeDiagonalTolerance = onToggleSwipeDiagonalTolerance
        self.onResetSwipeSensitivity = onResetSwipeSensitivity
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

    public var previewBoardBackground: TileColorRGB {
        activePalette.resolvedPalette(for: accessibilityMode).boardBackground
    }

    public func previewTileStyle(for value: Int) -> TileStyle {
        let base = activePalette.tileStyle(for: value, accessibilityMode: accessibilityMode)
        guard let contrastPreference else {
            return base
        }
        let adjusted = TileLabelContrastAdvisor.resolvedForeground(for: base, preference: contrastPreference)
        return TileStyle(
            value: base.value,
            displayText: base.displayText,
            background: base.background,
            foreground: adjusted,
            fontScale: base.fontScale,
            isEmpty: base.isEmpty
        )
    }

    public var contrastStandardAccessibilityLabel: String? {
        guard let contrastPreference else { return nil }
        return "Contrast standard: \(contrastPreference.standard.displayName)"
    }

    public var contrastAutoBoostAccessibilityLabel: String? {
        guard let contrastPreference else { return nil }
        return contrastPreference.autoBoostLowContrast ? "Auto contrast boost enabled" : "Auto contrast boost disabled"
    }

    public var previewContrastAudit: TileContrastAudit {
        TileLabelContrastAdvisor.audit(
            values: themePreviewValues,
            palette: activePalette,
            accessibilityMode: accessibilityMode,
            preference: contrastPreference
        )
    }

    public var previewMinimumContrastRatio: Double? {
        previewContrastAudit.minimumRatio
    }

    public var isPreviewBelowContrastThreshold: Bool {
        previewContrastAudit.isBelowThreshold
    }

    public var failingPreviewTileValues: [Int] {
        previewContrastAudit.failingTileValues
    }

    public var swipeDiagonalToleranceAccessibilityLabel: String? {
        guard let swipeSensitivitySnapshot else { return nil }
        return swipeSensitivitySnapshot.allowDiagonalTolerance ? "Diagonal swipe tolerance enabled" : "Diagonal swipe tolerance disabled"
    }

    public var swipeSensitivityAccessibilitySummary: String? {
        guard let swipeSensitivitySnapshot else { return nil }
        let diagonalText = swipeSensitivitySnapshot.allowDiagonalTolerance ? "diagonal on" : "diagonal off"
        return "Swipe: \(swipeSensitivitySnapshot.preset.displayName), \(Int(swipeSensitivitySnapshot.minimumDistance))pt, \(diagonalText)"
    }

    public var themePreviewAccessibilityLabel: String {
        var base = accessibilityMode == .standard
            ? "Theme preview: \(viewModel.settings.theme.rawValue)"
            : "Theme preview: \(viewModel.settings.theme.rawValue), \(accessibilityMode.rawValue)"
        if contrastPreference != nil {
            let audit = previewContrastAudit
            if let ratio = audit.minimumRatio {
                base += ", min contrast \(String(format: "%.1f", ratio)):1"
            }
            if audit.isBelowThreshold {
                let list = audit.failingTileValues.map(String.init).joined(separator: ", ")
                base += ", low contrast on \(list)"
            }
        }
        return base
    }

    public var resetDefaultsButtonAccessibilityValue: String {
        canResetDefaults ? "Custom settings active" : "Already at defaults"
    }

    public var settingsStatusBadgeText: String {
        canResetDefaults ? "Customized" : "Default"
    }

    public var settingsStatusBadgeAccessibilityLabel: String {
        "Settings status: \(settingsStatusBadgeText)"
    }

    public var soundSystemImage: String {
        viewModel.settings.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill"
    }

    public var hapticsSystemImage: String {
        viewModel.settings.hapticsEnabled ? "iphone.radiowaves.left.and.right" : "iphone"
    }

    public var reducedMotionSystemImage: String {
        viewModel.settings.reducedMotion ? "tortoise.fill" : "figure.walk"
    }

    public var moveHintsSystemImage: String {
        viewModel.settings.showMoveHints ? "lightbulb.fill" : "lightbulb.slash"
    }

    public var themeSystemImage: String {
        "paintpalette.fill"
    }

    public var statusBadgeAccentColor: Color {
        canResetDefaults ? .accentColor : .secondary
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "gearshape.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.accentColor)
                    .accessibilityHidden(true)
                Text("Settings")
                    .font(.headline)
                Spacer()
                Text(settingsStatusBadgeText)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(statusBadgeAccentColor.opacity(0.16))
                    .foregroundColor(statusBadgeAccentColor)
                    .clipShape(Capsule())
                    .accessibilityLabel(settingsStatusBadgeAccessibilityLabel)
            }
            if let dailyBadgeSummary {
                DailyChallengeStatsCardView(
                    summary: dailyBadgeSummary,
                    palette: activePalette
                )
            }
            HStack(spacing: 8) {
                Image(systemName: soundSystemImage)
                    .foregroundColor(viewModel.settings.soundEnabled ? .accentColor : .secondary)
                    .frame(width: 18)
                    .accessibilityHidden(true)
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
            }
            HStack(spacing: 8) {
                Image(systemName: hapticsSystemImage)
                    .foregroundColor(viewModel.settings.hapticsEnabled ? .accentColor : .secondary)
                    .frame(width: 18)
                    .accessibilityHidden(true)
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
            }
            HStack(spacing: 8) {
                Image(systemName: reducedMotionSystemImage)
                    .foregroundColor(viewModel.settings.reducedMotion ? .accentColor : .secondary)
                    .frame(width: 18)
                    .accessibilityHidden(true)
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
            }
            HStack(spacing: 8) {
                Image(systemName: moveHintsSystemImage)
                    .foregroundColor(viewModel.settings.showMoveHints ? .accentColor : .secondary)
                    .frame(width: 18)
                    .accessibilityHidden(true)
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
            }
            HStack(spacing: 8) {
                Image(systemName: themeSystemImage)
                    .foregroundColor(.accentColor)
                    .frame(width: 18)
                    .accessibilityHidden(true)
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
            }
            HStack(spacing: 6) {
                ForEach(themePreviewValues, id: \.self) { value in
                    let style = previewTileStyle(for: value)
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
            .padding(8)
            .background(
                Color(
                    red: previewBoardBackground.red,
                    green: previewBoardBackground.green,
                    blue: previewBoardBackground.blue
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.secondary.opacity(0.16), lineWidth: 1)
            )
            .cornerRadius(8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(themePreviewAccessibilityLabel)
            if let contrastPreference {
                VStack(alignment: .leading, spacing: 6) {
                    TileLabelContrastBadgeView(
                        preference: contrastPreference,
                        error: contrastError,
                        measuredMinRatio: previewMinimumContrastRatio,
                        isBelowThreshold: isPreviewBelowContrastThreshold,
                        failingTileValues: failingPreviewTileValues
                    )
                    HStack(spacing: 8) {
                        ForEach(TileContrastStandard.allCases, id: \.self) { standard in
                            Button(standard.displayName) {
                                onSelectContrastStandard?(standard)
                            }
                            .font(.caption2.weight(standard == contrastPreference.standard ? .bold : .regular))
                        }
                    }
                    .accessibilityLabel(contrastStandardAccessibilityLabel ?? "Contrast standard")
                    Toggle(
                        "Auto Boost Contrast",
                        isOn: Binding(
                            get: { contrastPreference.autoBoostLowContrast },
                            set: { newValue in
                                if newValue != contrastPreference.autoBoostLowContrast {
                                    onToggleContrastAutoBoost?()
                                }
                            }
                        )
                    )
                    .font(.caption)
                    .accessibilityLabel(contrastAutoBoostAccessibilityLabel ?? "Auto contrast boost")
                }
            }
            if let swipeSensitivitySnapshot {
                VStack(alignment: .leading, spacing: 6) {
                    SwipeSensitivityCardView(
                        snapshot: swipeSensitivitySnapshot,
                        error: swipeSensitivityError,
                        onSelectPreset: onSelectSwipeSensitivityPreset,
                        onReset: onResetSwipeSensitivity
                    )
                    .accessibilityValue(swipeSensitivityAccessibilitySummary ?? "")
                    Toggle(
                        "Allow Diagonal Swipes",
                        isOn: Binding(
                            get: { swipeSensitivitySnapshot.allowDiagonalTolerance },
                            set: { newValue in
                                if newValue != swipeSensitivitySnapshot.allowDiagonalTolerance {
                                    onToggleSwipeDiagonalTolerance?()
                                }
                            }
                        )
                    )
                    .font(.caption)
                    .accessibilityLabel(swipeDiagonalToleranceAccessibilityLabel ?? "Diagonal swipe tolerance")
                }
            }
            HStack(spacing: 8) {
                Button("Reset Defaults") {
                    viewModel.send(.resetDefaults)
                }
                .buttonStyle(PlainButtonStyle())
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(canResetDefaults ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.1))
                .foregroundColor(canResetDefaults ? .accentColor : .secondary)
                .clipShape(Capsule())
                .disabled(!canResetDefaults)
                .accessibilityLabel(resetDefaultsButtonAccessibilityLabel)
                .accessibilityHint(resetDefaultsButtonAccessibilityHint)
                .accessibilityValue(resetDefaultsButtonAccessibilityValue)
                if let onResetDailyStats {
                    Button("Reset Daily Stats") {
                        onResetDailyStats()
                    }
                    .buttonStyle(PlainButtonStyle())
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.red.opacity(0.12))
                    .foregroundColor(.red)
                    .clipShape(Capsule())
                    .accessibilityLabel(resetDailyStatsButtonAccessibilityLabel)
                    .accessibilityHint(resetDailyStatsButtonAccessibilityHint)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(settingsAccessibilitySummary)
    }
}
#endif
