import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenAccessibilityTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testActionButtonAccessibilityLabelsReflectState() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3101))
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        XCTAssertEqual(screen.dailyChallengeButtonAccessibilityLabel, "Start Daily Challenge")
        XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Open Settings")

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(screen.dailyChallengeButtonAccessibilityLabel, "Retry Daily Challenge")

        assembly.gameViewModel.toggleSettings()
        XCTAssertEqual(screen.settingsButtonAccessibilityLabel, "Close Settings")

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(screen.dailyChallengeButtonAccessibilityLabel, "Start Daily Challenge")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenAccessibilitySummaryIncludesModeThemeAndDailyBadge() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3102))
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)
        let initialSummary = screen.screenAccessibilitySummary
        XCTAssertTrue(initialSummary.contains("Standard"))
        XCTAssertTrue(initialSummary.contains("Theme classic"))
        XCTAssertTrue(initialSummary.contains("No streak, Not completed today"))

        assembly.settingsViewModel.send(.selectTheme(.dark))
        screen.triggerDailyChallengeAction()
        assembly.dailyStatsController.recordCompletion(for: seed, score: 2048, highestTile: 512)
        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)

        let updatedSummary = screen.screenAccessibilitySummary
        XCTAssertTrue(updatedSummary.contains("Daily"))
        XCTAssertTrue(updatedSummary.contains("Theme dark"))
        XCTAssertTrue(updatedSummary.contains("1d streak, Completed today"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testScreenAccessibilitySummaryOmitsBadgeWhenNil() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 3103)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        let summary = screen.screenAccessibilitySummary
        XCTAssertTrue(summary.contains("Standard"))
        XCTAssertTrue(summary.contains("Theme classic"))
        XCTAssertFalse(summary.contains("streak"))
        XCTAssertFalse(summary.contains("Completed today"))
    }
    #endif
}
