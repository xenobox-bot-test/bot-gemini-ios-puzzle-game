import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeStatsCardTests: XCTestCase {
    func testCardContentFormatsSummaryFieldsDeterministically() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 4,
            longestStreak: 11,
            totalCompletedDays: 18,
            highestDailyScore: 6200,
            isCompletedToday: true
        )
        let content = DailyChallengeStatsCardContent(summary: summary)
        XCTAssertEqual(content.activeStreakText, "4d")
        XCTAssertEqual(content.longestStreakText, "11d")
        XCTAssertEqual(content.completedDaysText, "18")
        XCTAssertEqual(content.highestScoreText, "6200")
        XCTAssertEqual(content.todayStatusText, "Today cleared")
    }

    func testCardContentForEmptySummaryDisplaysZeroesAndOpenStatus() {
        let seed = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        let summary = DailyChallengeBadgeSummary.from(stats: DailyChallengeStats(), asOf: seed)
        let content = DailyChallengeStatsCardContent(summary: summary)
        XCTAssertEqual(content.activeStreakText, "0d")
        XCTAssertEqual(content.longestStreakText, "0d")
        XCTAssertEqual(content.completedDaysText, "0")
        XCTAssertEqual(content.highestScoreText, "0")
        XCTAssertEqual(content.todayStatusText, "Today open")
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewAndSettingsViewWireSummaryAndThemePalette() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 3,
            longestStreak: 7,
            totalCompletedDays: 9,
            highestDailyScore: 4096,
            isCompletedToday: true
        )
        let cardView = DailyChallengeStatsCardView(summary: summary, palette: .forTheme(.dark))
        XCTAssertEqual(cardView.summary, summary)
        XCTAssertEqual(cardView.content.highestScoreText, "4096")
        XCTAssertEqual(cardView.palette, .forTheme(.dark))

        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let defaultSettingsView = PuzzleSettingsView(viewModel: settingsViewModel)
        XCTAssertNil(defaultSettingsView.dailyBadgeSummary)
        XCTAssertEqual(defaultSettingsView.activePalette, .forTheme(.classic))

        settingsViewModel.send(.selectTheme(.highContrast))
        let settingsWithCard = PuzzleSettingsView(viewModel: settingsViewModel, dailyBadgeSummary: summary)
        XCTAssertEqual(settingsWithCard.dailyBadgeSummary, summary)
        XCTAssertEqual(settingsWithCard.activePalette, .forTheme(.highContrast))
    }
    #endif

    func testStreakMilestoneProgressAndIconScaleAcrossRanges() {
        let empty = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(empty.streakMilestoneTarget, 3)
        XCTAssertEqual(empty.streakMilestoneProgress, 0.0, accuracy: 0.0001)
        XCTAssertEqual(empty.streakMilestoneLabel, "0 / 3d to next streak badge")
        XCTAssertEqual(empty.streakSystemImage, "calendar")

        let week = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 7,
                longestStreak: 7,
                totalCompletedDays: 7,
                highestDailyScore: 2048,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(week.streakMilestoneTarget, 14)
        XCTAssertEqual(week.streakMilestoneProgress, 0.5, accuracy: 0.0001)
        XCTAssertEqual(week.streakMilestoneLabel, "7 / 14d to next streak badge")
        XCTAssertEqual(week.streakSystemImage, "flame.fill")

        let century = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 120,
                longestStreak: 120,
                totalCompletedDays: 120,
                highestDailyScore: 32768,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(century.streakMilestoneTarget, 200)
        XCTAssertEqual(century.streakMilestoneProgress, 0.6, accuracy: 0.0001)
        XCTAssertEqual(century.streakMilestoneLabel, "120 / 200d to next streak badge")
        XCTAssertEqual(century.streakSystemImage, "flame.fill")
    }

    func testNextStreakMilestonePreventsOverflowAndExposesAccessibilityValue() {
        let negative = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: -5,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(negative.streakMilestoneTarget, 3)
        XCTAssertEqual(negative.streakMilestoneProgress, 0.0, accuracy: 0.0001)
        XCTAssertEqual(negative.streakSystemImage, "calendar")
        XCTAssertEqual(negative.accessibilityValue, "0 / 3d to next streak badge")

        XCTAssertEqual(DailyChallengeStatsCardContent.nextStreakMilestone(for: Int.max), Int.max)
        XCTAssertEqual(DailyChallengeStatsCardContent.nextStreakMilestone(for: Int.max - 50), (Int.max / 100) * 100)
        XCTAssertEqual(DailyChallengeStatsCardContent.nextStreakMilestone(for: Int.max - 7), Int.max)

        let huge = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: Int.max,
                longestStreak: Int.max,
                totalCompletedDays: 1,
                highestDailyScore: 100,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(huge.streakMilestoneTarget, Int.max)
        XCTAssertEqual(huge.streakMilestoneProgress, 1.0, accuracy: 0.0001)
        XCTAssertEqual(huge.accessibilityValue, "\(Int.max) / \(Int.max)d to next streak badge")
    }
}
