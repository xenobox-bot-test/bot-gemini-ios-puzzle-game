import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenAccessibilityEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScreenAccessibilitySummaryTracksAllThemesAndResetDefaults() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3201))
        let screen = assembly.makeScreen()

        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Theme classic"))

        assembly.settingsViewModel.send(.selectTheme(.highContrast))
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Theme highContrast"))

        assembly.settingsViewModel.send(.selectTheme(.dark))
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Theme dark"))

        assembly.settingsViewModel.send(.resetDefaults)
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Theme classic"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testExplicitBadgeOverrideTakesPrecedenceInAccessibilitySummary() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3202))
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: referenceDate)

        assembly.dailyStatsController.recordCompletion(for: seed, score: 512, highestTile: 128)
        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed)

        let overrideSummary = DailyChallengeBadgeSummary(
            activeStreak: 7,
            longestStreak: 12,
            totalCompletedDays: 20,
            highestDailyScore: 8192,
            isCompletedToday: false
        )
        let screen = PuzzleGameScreen(
            viewModel: assembly.gameViewModel,
            settingsViewModel: assembly.settingsViewModel,
            dailyBadgeSummary: overrideSummary,
            dailyReferenceDate: referenceDate
        )

        let summary = screen.screenAccessibilitySummary
        XCTAssertTrue(summary.contains("7d streak, Not completed today"))
        XCTAssertFalse(summary.contains("1d streak"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMultiDayStreakAndResetUpdateAccessibilitySummary() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3203))
        let day1 = Date(timeIntervalSince1970: 1_797_724_800)
        let day2 = Date(timeIntervalSince1970: 1_797_811_200)
        let day3 = Date(timeIntervalSince1970: 1_797_897_600)
        let seed1 = DailyChallengeSeed(date: day1)
        let seed2 = DailyChallengeSeed(date: day2)
        let seed3 = DailyChallengeSeed(date: day3)

        assembly.dailyStatsController.recordCompletion(for: seed1, score: 512, highestTile: 128)
        assembly.dailyStatsController.recordCompletion(for: seed2, score: 1024, highestTile: 256)
        assembly.dailyStatsController.recordCompletion(for: seed3, score: 2048, highestTile: 512)
        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed3)

        let screen = assembly.makeScreen(dailyReferenceDate: day3)
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("3d streak, Completed today"))

        screen.triggerResetDailyStats()
        assembly.gameViewModel.refreshDailyBadgeSummary(asOf: seed3)
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("No streak, Not completed today"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSizeChangeUpdatesSummaryAndExitsDailyMode() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 3204))
        let referenceDate = Date(timeIntervalSince1970: 1_797_897_600)
        let screen = assembly.makeScreen(dailyReferenceDate: referenceDate)

        screen.triggerDailyChallengeAction()
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Daily"))
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Board 4x4"))

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        let updated = screen.screenAccessibilitySummary
        XCTAssertTrue(updated.contains("Standard"))
        XCTAssertTrue(updated.contains("Board 5x5"))
        XCTAssertFalse(updated.contains("Daily"))
    }
    #endif
}
