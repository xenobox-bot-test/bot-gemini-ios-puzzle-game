#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleGameAppAssembly {
    public let settingsController: PuzzleSettingsController
    public let dailyStatsController: DailyChallengeStatsController
    public let coordinator: PuzzleGameCoordinator
    public let settingsViewModel: PuzzleSettingsViewModel
    public let gameViewModel: PuzzleGameViewModel
    public let feedbackDispatcher: PuzzleFeedbackDispatcher

    public init(
        gameStore: GameStateStore = InMemoryGameStateStore(),
        settingsStore: PuzzleSettingsStore = InMemoryPuzzleSettingsStore(),
        dailyStatsStore: DailyChallengeStatsStore = InMemoryDailyChallengeStatsStore(),
        defaultSize: BoardSizeOption = .fourByFour,
        generator: SeededGenerator,
        onSound: ((PuzzleSoundEffect) -> Void)? = nil,
        onHaptic: ((PuzzleHapticStyle) -> Void)? = nil
    ) {
        let settingsController = PuzzleSettingsController(store: settingsStore)
        let dailyStatsController = DailyChallengeStatsController(store: dailyStatsStore)
        let feedbackDispatcher = PuzzleFeedbackDispatcher(onSound: onSound, onHaptic: onHaptic)
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            defaultSize: defaultSize,
            generator: generator,
            feedbackDispatcher: feedbackDispatcher,
            settingsProvider: { settingsController.settings },
            dailyStatsController: dailyStatsController
        )

        self.settingsController = settingsController
        self.dailyStatsController = dailyStatsController
        self.feedbackDispatcher = feedbackDispatcher
        self.coordinator = coordinator
        self.settingsViewModel = PuzzleSettingsViewModel(controller: settingsController)
        self.gameViewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            dailyStatsController: dailyStatsController
        )
    }

    public func makeScreen(dailyReferenceDate: Date = Date()) -> PuzzleGameScreen {
        PuzzleGameScreen(
            viewModel: gameViewModel,
            settingsViewModel: settingsViewModel,
            dailyReferenceDate: dailyReferenceDate
        )
    }
}
#endif
