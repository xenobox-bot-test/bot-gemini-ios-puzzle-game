import XCTest
@testable import PuzzleGameCore

final class DailyChallengeAccessibilityTests: XCTestCase {
    func testBadgeSummaryAccessibilityLabelForInactiveAndActiveStates() {
        let inactive = DailyChallengeBadgeSummary(
            activeStreak: 0,
            longestStreak: 0,
            totalCompletedDays: 0,
            highestDailyScore: 0,
            isCompletedToday: false
        )
        XCTAssertEqual(inactive.accessibilityLabel, "No streak, Today open, Best 0d · 0 done")

        let active = DailyChallengeBadgeSummary(
            activeStreak: 3,
            longestStreak: 5,
            totalCompletedDays: 7,
            highestDailyScore: 2048,
            isCompletedToday: true
        )
        XCTAssertEqual(active.accessibilityLabel, "3d streak, Today cleared, Best 5d · 7 done")
    }

    func testBadgeSummaryAccessibilityLabelClampsNegativeValues() {
        let clamped = DailyChallengeBadgeSummary(
            activeStreak: -2,
            longestStreak: -4,
            totalCompletedDays: -1,
            highestDailyScore: -100,
            isCompletedToday: false
        )
        XCTAssertEqual(clamped.accessibilityLabel, "No streak, Today open, Best 0d · 0 done")
    }

    func testStatsCardContentAccessibilityLabel() {
        let empty = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(
            empty.accessibilityLabel,
            "Daily Challenge Stats, Today open, Streak 0d, Longest 0d, Done 0, Best Score 0"
        )

        let populated = DailyChallengeStatsCardContent(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 4,
                longestStreak: 9,
                totalCompletedDays: 12,
                highestDailyScore: 4096,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(
            populated.accessibilityLabel,
            "Daily Challenge Stats, Today cleared, Streak 4d, Longest 9d, Done 12, Best Score 4096"
        )
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDailyChallengeViewsExposeMatchingAccessibilityLabels() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 2,
            longestStreak: 6,
            totalCompletedDays: 8,
            highestDailyScore: 1536,
            isCompletedToday: true
        )
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let badgeView = DailyChallengeBadgeView(summary: summary, palette: palette)
            XCTAssertEqual(badgeView.accessibilityLabel, summary.accessibilityLabel)
            _ = badgeView.body

            let cardView = DailyChallengeStatsCardView(summary: summary, palette: palette)
            XCTAssertEqual(cardView.accessibilityLabel, cardView.content.accessibilityLabel)
            _ = cardView.body
        }
    }
    #endif
}
