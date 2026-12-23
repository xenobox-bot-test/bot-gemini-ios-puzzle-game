import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintSummaryTests: XCTestCase {
    func testScreenAccessibilitySummaryReflectsMoveHintSetting() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 83)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: settingsViewModel
        )

        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints enabled"))
        XCTAssertFalse(screen.screenAccessibilitySummary.contains("Move hints disabled"))

        settingsViewModel.toggleMoveHints()
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints disabled"))
        XCTAssertFalse(screen.screenAccessibilitySummary.contains("Move hints enabled"))

        settingsViewModel.send(.resetDefaults)
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints enabled"))
        XCTAssertFalse(screen.screenAccessibilitySummary.contains("Move hints disabled"))
    }

    func testScreenAccessibilitySummaryPreservesThemeAndBadgeWithMoveHintsDisabled() {
        let referenceDate = Date(timeIntervalSince1970: 1_797_724_800)
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 89)
        )
        let badgeSummary = DailyChallengeBadgeSummary(
            activeStreak: 2,
            longestStreak: 2,
            totalCompletedDays: 2,
            highestDailyScore: 1024,
            isCompletedToday: true
        )
        assembly.settingsViewModel.send(.selectTheme(.dark))
        assembly.settingsViewModel.toggleMoveHints()
        let screen = PuzzleGameScreen(
            viewModel: assembly.gameViewModel,
            settingsViewModel: assembly.settingsViewModel,
            dailyBadgeSummary: badgeSummary,
            dailyReferenceDate: referenceDate
        )

        let summary = screen.screenAccessibilitySummary
        XCTAssertTrue(summary.hasPrefix("Standard,"))
        XCTAssertTrue(summary.contains("Theme dark"))
        XCTAssertTrue(summary.contains("Move hints disabled"))
        XCTAssertTrue(summary.contains("2d streak, Completed today"))
    }
}
#endif
