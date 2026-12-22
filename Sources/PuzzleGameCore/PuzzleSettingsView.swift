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
            Button("Reset Defaults") {
                viewModel.send(.resetDefaults)
            }
            if let onResetDailyStats {
                Button("Reset Daily Stats") {
                    onResetDailyStats()
                }
            }
        }
        .padding()
    }
}
#endif
