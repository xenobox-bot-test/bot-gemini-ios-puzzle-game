import XCTest
@testable import PuzzleGameCore

final class DailyChallengeAccessibilityEdgeCasesTests: XCTestCase {
    func testAccessibilityLabelsFromEmptyStats() {
        let stats = DailyChallengeStats()
        let seed = DailyChallengeSeed(year: 2026, month: 12, day: 22)
        let summary = DailyChallengeBadgeSummary.from(stats: stats, asOf: seed)
        let content = DailyChallengeStatsCardContent(summary: summary)

        XCTAssertEqual(summary.accessibilityLabel, "No streak, Today open, Best 0d · 0 done")
        XCTAssertEqual(
            content.accessibilityLabel,
            "Daily Challenge Stats, Today open, Streak 0d, Longest 0d, Done 0, Best Score 0"
        )
    }

    func testAccessibilityLabelsPreserveStreakOnOneDayGapAndBreakOnTwoDayGap() {
        var stats = DailyChallengeStats()
        let day1 = DailyChallengeSeed(year: 2026, month: 12, day: 20)
        let day2 = DailyChallengeSeed(year: 2026, month: 12, day: 21)
        let day3 = DailyChallengeSeed(year: 2026, month: 12, day: 22)
        let day4 = DailyChallengeSeed(year: 2026, month: 12, day: 23)

        stats.recordCompletion(for: day1, score: 512, highestTile: 64)
        stats.recordCompletion(for: day2, score: 1024, highestTile: 128)

        let oneDayGapSummary = DailyChallengeBadgeSummary.from(stats: stats, asOf: day3)
        let oneDayGapContent = DailyChallengeStatsCardContent(summary: oneDayGapSummary)
        XCTAssertEqual(oneDayGapSummary.accessibilityLabel, "2d streak, Today open, Best 2d · 2 done")
        XCTAssertEqual(
            oneDayGapContent.accessibilityLabel,
            "Daily Challenge Stats, Today open, Streak 2d, Longest 2d, Done 2, Best Score 1024"
        )

        let twoDayGapSummary = DailyChallengeBadgeSummary.from(stats: stats, asOf: day4)
        let twoDayGapContent = DailyChallengeStatsCardContent(summary: twoDayGapSummary)
        XCTAssertEqual(twoDayGapSummary.accessibilityLabel, "No streak, Today open, Best 2d · 2 done")
        XCTAssertEqual(
            twoDayGapContent.accessibilityLabel,
            "Daily Challenge Stats, Today open, Streak 0d, Longest 2d, Done 2, Best Score 1024"
        )
    }

    func testAccessibilityLabelsKeepHighestScoreAcrossSameDayRetriesAndClampNegativeScore() {
        var stats = DailyChallengeStats()
        let seed = DailyChallengeSeed(year: 2026, month: 12, day: 22)

        stats.recordCompletion(for: seed, score: -50, highestTile: 16)
        stats.recordCompletion(for: seed, score: 2048, highestTile: 256)
        stats.recordCompletion(for: seed, score: 1024, highestTile: 128)

        let summary = DailyChallengeBadgeSummary.from(stats: stats, asOf: seed)
        let content = DailyChallengeStatsCardContent(summary: summary)

        XCTAssertEqual(summary.accessibilityLabel, "1d streak, Today cleared, Best 1d · 1 done")
        XCTAssertEqual(
            content.accessibilityLabel,
            "Daily Challenge Stats, Today cleared, Streak 1d, Longest 1d, Done 1, Best Score 2048"
        )
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewsMatchIntegratedSummaryLabelsAfterStatsUpdate() {
        var stats = DailyChallengeStats()
        let day1 = DailyChallengeSeed(year: 2026, month: 12, day: 21)
        let day2 = DailyChallengeSeed(year: 2026, month: 12, day: 22)

        stats.recordCompletion(for: day1, score: 300, highestTile: 32)
        let beforeToday = DailyChallengeBadgeSummary.from(stats: stats, asOf: day2)
        XCTAssertEqual(
            DailyChallengeBadgeView(summary: beforeToday).accessibilityLabel,
            "1d streak, Today open, Best 1d · 1 done"
        )
        XCTAssertEqual(
            DailyChallengeStatsCardView(summary: beforeToday).accessibilityLabel,
            "Daily Challenge Stats, Today open, Streak 1d, Longest 1d, Done 1, Best Score 300"
        )

        stats.recordCompletion(for: day2, score: 900, highestTile: 128)
        let afterToday = DailyChallengeBadgeSummary.from(stats: stats, asOf: day2)
        XCTAssertEqual(
            DailyChallengeBadgeView(summary: afterToday).accessibilityLabel,
            "2d streak, Today cleared, Best 2d · 2 done"
        )
        XCTAssertEqual(
            DailyChallengeStatsCardView(summary: afterToday).accessibilityLabel,
            "Daily Challenge Stats, Today cleared, Streak 2d, Longest 2d, Done 2, Best Score 900"
        )
    }
    #endif
}
