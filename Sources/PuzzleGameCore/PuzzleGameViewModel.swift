#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleGameViewModel: ObservableObject {
    @Published public private(set) var rootState: PuzzleRootState
    @Published public private(set) var activeDailyDateIdentifier: String?
    @Published public private(set) var lastRestoreError: GamePersistenceError?
    @Published public private(set) var lastSaveError: Error?
    @Published public private(set) var activeBanner: GameStatusBanner?
    @Published public private(set) var dailyBadgeSummary: DailyChallengeBadgeSummary?
    @Published public var isSettingsPresented: Bool

    public let dispatcher: PuzzleGameActionDispatcher
    public let dailyStatsController: DailyChallengeStatsController?

    public init(
        coordinator: PuzzleGameCoordinator,
        isSettingsPresented: Bool = false,
        dailyStatsController: DailyChallengeStatsController? = nil
    ) {
        self.dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        self.dailyStatsController = dailyStatsController ?? coordinator.dailyStatsController
        self.rootState = coordinator.currentRootState
        self.activeDailyDateIdentifier = coordinator.activeDailyDateIdentifier
        self.lastRestoreError = coordinator.lastRestoreError
        self.lastSaveError = coordinator.lastSaveError
        self.activeBanner = dispatcher.activeBanner
        self.isSettingsPresented = isSettingsPresented
        self.dailyBadgeSummary = Self.computeDailyBadgeSummary(
            controller: self.dailyStatsController,
            seed: coordinator.activeDailySeed
        )
    }

    public func send(_ action: PuzzleGameAction) {
        rootState = dispatcher.dispatch(action)
        activeDailyDateIdentifier = dispatcher.coordinator.activeDailyDateIdentifier
        lastRestoreError = dispatcher.coordinator.lastRestoreError
        lastSaveError = dispatcher.coordinator.lastSaveError
        activeBanner = dispatcher.activeBanner
        refreshDailyBadgeSummary()
    }

    public func refreshDailyBadgeSummary(asOf seed: DailyChallengeSeed? = nil) {
        let targetSeed = seed ?? dispatcher.coordinator.activeDailySeed
        dailyBadgeSummary = Self.computeDailyBadgeSummary(
            controller: dailyStatsController,
            seed: targetSeed
        )
    }

    public func dismissActiveBanner() {
        guard let banner = activeBanner else {
            return
        }
        send(.dismissBanner(banner.kind.key))
    }

    public func toggleSettings() {
        isSettingsPresented.toggle()
    }

    public func setSettingsPresented(_ presented: Bool) {
        isSettingsPresented = presented
    }

    public func handleDrag(dx: Double, dy: Double) {
        send(.swipe(SwipeVector(dx: dx, dy: dy)))
    }

    private static func computeDailyBadgeSummary(
        controller: DailyChallengeStatsController?,
        seed: DailyChallengeSeed?
    ) -> DailyChallengeBadgeSummary? {
        guard let controller, let seed else {
            return nil
        }
        return controller.badgeSummary(asOf: seed)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleGameScreen: View {
    @ObservedObject private var viewModel: PuzzleGameViewModel
    @ObservedObject private var settingsViewModel: PuzzleSettingsViewModel
    public let dailyBadgeSummary: DailyChallengeBadgeSummary?

    public init(
        viewModel: PuzzleGameViewModel,
        settingsViewModel: PuzzleSettingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        ),
        dailyBadgeSummary: DailyChallengeBadgeSummary? = nil
    ) {
        self.viewModel = viewModel
        self.settingsViewModel = settingsViewModel
        self.dailyBadgeSummary = dailyBadgeSummary
    }

    public var activePalette: PuzzleThemePalette {
        PuzzleThemePalette.forTheme(settingsViewModel.settings.theme)
    }

    public var resolvedDailyBadgeSummary: DailyChallengeBadgeSummary? {
        dailyBadgeSummary ?? viewModel.dailyBadgeSummary
    }

    public var body: some View {
        VStack(spacing: 12) {
            HStack {
                if let badgeSummary = resolvedDailyBadgeSummary {
                    DailyChallengeBadgeView(
                        summary: badgeSummary,
                        palette: activePalette
                    )
                }
                Spacer()
                Button("Settings") {
                    viewModel.toggleSettings()
                }
            }
            if let banner = viewModel.activeBanner {
                GameStatusBannerView(
                    banner: banner,
                    onDismiss: { viewModel.dismissActiveBanner() }
                )
            }
            PuzzleRootView(
                state: viewModel.rootState,
                palette: activePalette,
                onUndo: { viewModel.send(.undo) },
                onReset: { viewModel.send(.startNewGame) },
                onSelectSize: { viewModel.send(.selectBoardSize($0)) }
            )
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onEnded { value in
                        viewModel.handleDrag(
                            dx: Double(value.translation.width),
                            dy: Double(value.translation.height)
                        )
                    }
            )
        }
        .sheet(isPresented: $viewModel.isSettingsPresented) {
            PuzzleSettingsView(viewModel: settingsViewModel)
        }
    }
}
#endif
