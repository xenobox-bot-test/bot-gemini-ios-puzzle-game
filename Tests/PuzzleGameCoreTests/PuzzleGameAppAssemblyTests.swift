import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyConnectsSettingsFeedbackThemeAndDailyBadgeEndToEnd() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board))

        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            settingsStore: InMemoryPuzzleSettingsStore(),
            dailyStatsStore: InMemoryDailyChallengeStatsStore(),
            generator: SeededGenerator(seed: 2701),
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)
        XCTAssertEqual(screen.activePalette, .forTheme(.classic))

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: -80, dy: 0)))
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.sound, .merge)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.haptic, .medium)
        XCTAssertEqual(sounds, [.merge])
        XCTAssertEqual(haptics, [.medium])

        assembly.settingsViewModel.send(.toggleSound)
        assembly.settingsViewModel.send(.toggleReducedMotion)
        assembly.settingsViewModel.send(.selectTheme(.dark))
        XCTAssertEqual(screen.activePalette, .forTheme(.dark))

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.sound, nil)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.haptic, .light)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.animationDuration, 0.0)
        XCTAssertEqual(assembly.gameViewModel.dailyBadgeSummary?.activeStreak, 0)

        let seed = DailyChallengeSeed(date: referenceDate)
        assembly.dailyStatsController.recordCompletion(for: seed, score: 2048, highestTile: 512)
        assembly.gameViewModel.refreshDailyBadgeSummary()
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.isCompletedToday, true)

        screen.triggerResetDailyStats()
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.isCompletedToday, false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyPropagatesSettingsResetDefaultsToFeedbackAndPalette() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 2702))
        let screen = assembly.makeScreen()

        assembly.settingsViewModel.send(.toggleSound)
        assembly.settingsViewModel.send(.toggleHaptics)
        assembly.settingsViewModel.send(.toggleReducedMotion)
        assembly.settingsViewModel.send(.selectTheme(.highContrast))
        XCTAssertEqual(screen.activePalette, .forTheme(.highContrast))

        assembly.settingsViewModel.send(.resetDefaults)
        XCTAssertEqual(screen.activePalette, .forTheme(.classic))
        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.sound, .slide)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.haptic, .light)
        XCTAssertFalse(assembly.coordinator.lastFeedbackPlan?.isMotionReduced ?? true)
    }
    #endif
}
