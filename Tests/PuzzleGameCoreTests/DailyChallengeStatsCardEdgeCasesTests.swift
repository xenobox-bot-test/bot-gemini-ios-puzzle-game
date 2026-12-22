import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeStatsCardEdgeCasesTests: XCTestCase {
    func testCardContentFormatsLongStreakAndHighScore() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 30,
            longestStreak: 45,
            totalCompletedDays: 120,
            highestDailyScore: 1_048_576,
            isCompletedToday: true
        )
        let content = DailyChallengeStatsCardContent(summary: summary)
        XCTAssertEqual(content.activeStreakText, "30d")
        XCTAssertEqual(content.longestStreakText, "45d")
        XCTAssertEqual(content.completedDaysText, "120")
        XCTAssertEqual(content.highestScoreText, "1048576")
        XCTAssertEqual(content.todayStatusText, "Today cleared")
    }

    func testCardContentClampsNegativeSummaryValuesToZeroes() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: -3,
            longestStreak: -8,
            totalCompletedDays: -2,
            highestDailyScore: -500,
            isCompletedToday: false
        )
        let content = DailyChallengeStatsCardContent(summary: summary)
        XCTAssertEqual(content.activeStreakText, "0d")
        XCTAssertEqual(content.longestStreakText, "0d")
        XCTAssertEqual(content.completedDaysText, "0")
        XCTAssertEqual(content.highestScoreText, "0")
        XCTAssertEqual(content.todayStatusText, "Today open")
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewDefaultsToClassicAndSupportsAllThemes() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 2,
            longestStreak: 5,
            totalCompletedDays: 7,
            highestDailyScore: 3000,
            isCompletedToday: true
        )
        let defaultCard = DailyChallengeStatsCardView(summary: summary)
        XCTAssertEqual(defaultCard.palette, .forTheme(.classic))

        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let themedCard = DailyChallengeStatsCardView(summary: summary, palette: palette)
            XCTAssertEqual(themedCard.palette, palette)
            XCTAssertEqual(themedCard.content, DailyChallengeStatsCardContent(summary: summary))
        }
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCardContentReflectsZeroValuesImmediatelyAfterStatsReset() throws {
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 2601),
            dailyStatsController: statsController
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let seed = DailyChallengeSeed(date: date)

        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        statsController.recordCompletion(for: seed, score: 4200, highestTile: 512)
        viewModel.refreshDailyBadgeSummary()

        let beforeReset = try XCTUnwrap(viewModel.dailyBadgeSummary)
        XCTAssertEqual(DailyChallengeStatsCardContent(summary: beforeReset).highestScoreText, "4200")
        XCTAssertEqual(DailyChallengeStatsCardContent(summary: beforeReset).todayStatusText, "Today cleared")

        viewModel.resetDailyChallengeStats()
        let afterReset = try XCTUnwrap(viewModel.dailyBadgeSummary)
        let resetContent = DailyChallengeStatsCardContent(summary: afterReset)
        XCTAssertEqual(resetContent.activeStreakText, "0d")
        XCTAssertEqual(resetContent.longestStreakText, "0d")
        XCTAssertEqual(resetContent.completedDaysText, "0")
        XCTAssertEqual(resetContent.highestScoreText, "0")
        XCTAssertEqual(resetContent.todayStatusText, "Today open")
    }
    #endif
}
