import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyLoadsPrepopulatedStoresOnInit() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board, bestScore: 64))

        let settingsStore = InMemoryPuzzleSettingsStore()
        try settingsStore.save(PuzzleSettings(
            soundEnabled: false,
            hapticsEnabled: false,
            reducedMotion: true,
            theme: .highContrast
        ))

        let dailyStatsStore = InMemoryDailyChallengeStatsStore()
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)
        let seededStatsController = DailyChallengeStatsController(store: dailyStatsStore)
        seededStatsController.recordCompletion(for: seed, score: 1024, highestTile: 256)

        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            settingsStore: settingsStore,
            dailyStatsStore: dailyStatsStore,
            generator: SeededGenerator(seed: 2801),
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)
        XCTAssertEqual(assembly.gameViewModel.rootState.bestScore, 64)
        XCTAssertEqual(screen.activePalette, .forTheme(.highContrast))
        XCTAssertEqual(assembly.settingsViewModel.settings.soundEnabled, false)
        XCTAssertEqual(assembly.settingsViewModel.settings.hapticsEnabled, false)
        XCTAssertEqual(assembly.settingsViewModel.settings.reducedMotion, true)

        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: referenceDate)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.activeStreak, 1)
        XCTAssertEqual(screen.resolvedDailyBadgeSummary?.isCompletedToday, true)

        assembly.gameViewModel.send(.swipe(SwipeVector(dx: -80, dy: 0)))
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertTrue(haptics.isEmpty)
        XCTAssertNil(assembly.coordinator.lastFeedbackPlan?.sound)
        XCTAssertNil(assembly.coordinator.lastFeedbackPlan?.haptic)
        XCTAssertEqual(assembly.coordinator.lastFeedbackPlan?.animationDuration, 0.0)
        XCTAssertTrue(assembly.coordinator.lastFeedbackPlan?.isMotionReduced ?? false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyHonorsCustomDefaultBoardSize() {
        let assembly = PuzzleGameAppAssembly(
            defaultSize: .fiveByFive,
            generator: SeededGenerator(seed: 2802)
        )
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        XCTAssertEqual(assembly.gameViewModel.rootState.board.size, 5)

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(assembly.gameViewModel.rootState.board.size, 5)
        XCTAssertTrue(assembly.gameViewModel.isDailyChallengeActive)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.gameViewModel.rootState.board.size, 5)
        XCTAssertFalse(assembly.gameViewModel.isDailyChallengeActive)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeScreenSharesUnderlyingStateAcrossInstances() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 2803))
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let firstScreen = assembly.makeScreen(dailyReferenceDate: referenceDate)
        let secondScreen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        assembly.settingsViewModel.send(.selectTheme(.dark))
        XCTAssertEqual(firstScreen.activePalette, .forTheme(.dark))
        XCTAssertEqual(secondScreen.activePalette, .forTheme(.dark))

        firstScreen.triggerDailyChallengeAction()
        XCTAssertTrue(secondScreen.viewModel.isDailyChallengeActive)

        let seed = DailyChallengeSeed(date: referenceDate)
        assembly.dailyStatsController.recordCompletion(for: seed, score: 512, highestTile: 128)
        firstScreen.viewModel.refreshDailyBadgeSummary(asOf: referenceDate)
        XCTAssertEqual(secondScreen.resolvedDailyBadgeSummary?.activeStreak, 1)

        secondScreen.triggerResetDailyStats()
        XCTAssertEqual(firstScreen.resolvedDailyBadgeSummary?.activeStreak, 0)
        XCTAssertEqual(firstScreen.resolvedDailyBadgeSummary?.isCompletedToday, false)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblySuppressesCallbacksWhenFeedbackToggledOffMidSession() {
        var sounds: [PuzzleSoundEffect] = []
        var haptics: [PuzzleHapticStyle] = []
        let assembly = PuzzleGameAppAssembly(
            generator: SeededGenerator(seed: 2804),
            onSound: { sounds.append($0) },
            onHaptic: { haptics.append($0) }
        )

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(sounds.count, 1)
        XCTAssertEqual(haptics.count, 1)

        assembly.settingsViewModel.send(.toggleSound)
        assembly.settingsViewModel.send(.toggleHaptics)
        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(sounds.count, 1)
        XCTAssertEqual(haptics.count, 1)
        XCTAssertNil(assembly.coordinator.lastFeedbackPlan?.sound)
        XCTAssertNil(assembly.coordinator.lastFeedbackPlan?.haptic)
    }
    #endif
}
