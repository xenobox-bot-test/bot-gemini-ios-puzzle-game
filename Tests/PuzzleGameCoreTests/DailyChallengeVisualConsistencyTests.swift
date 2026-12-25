import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class DailyChallengeVisualConsistencyTests: XCTestCase {
    func testStatsCardAccentColorAndBorderOpacityAcrossStates() {
        let idle = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(idle.statusAccentColor, .secondary)
        XCTAssertEqual(idle.cardBorderOpacity, 0.2, accuracy: 0.0001)

        let atRisk = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 4,
                longestStreak: 6,
                totalCompletedDays: 10,
                highestDailyScore: 4096,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(atRisk.statusAccentColor, .orange)
        XCTAssertEqual(atRisk.cardBorderOpacity, 0.35, accuracy: 0.0001)

        let cleared = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 5,
                longestStreak: 6,
                totalCompletedDays: 11,
                highestDailyScore: 4096,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(cleared.statusAccentColor, .green)
        XCTAssertEqual(cleared.cardBorderOpacity, 0.35, accuracy: 0.0001)
    }

    func testBadgeViewChipAndPillColorsFollowStatusTint() {
        let idleBadge = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(idleBadge.iconChipBackgroundColor, Color.secondary.opacity(0.14))
        XCTAssertEqual(idleBadge.statusPillBackgroundColor, Color.secondary.opacity(0.14))

        let atRiskBadge = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 3,
                longestStreak: 5,
                totalCompletedDays: 8,
                highestDailyScore: 2048,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(atRiskBadge.iconChipBackgroundColor, Color.orange.opacity(0.14))
        XCTAssertEqual(atRiskBadge.statusPillBackgroundColor, Color.orange.opacity(0.14))

        let clearedBadge = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 4,
                longestStreak: 5,
                totalCompletedDays: 9,
                highestDailyScore: 2048,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(clearedBadge.iconChipBackgroundColor, Color.green.opacity(0.14))
        XCTAssertEqual(clearedBadge.statusPillBackgroundColor, Color.green.opacity(0.14))
    }

    func testStatsCardIconTintAndBadgeAccessibilityHintMatchState() {
        let idleSummary = DailyChallengeBadgeSummary(
            activeStreak: 0,
            longestStreak: 0,
            totalCompletedDays: 0,
            highestDailyScore: 0,
            isCompletedToday: false
        )
        XCTAssertEqual(DailyChallengeStatsCardView(summary: idleSummary).streakIconTintColor, .secondary)
        XCTAssertEqual(
            DailyChallengeBadgeView(summary: idleSummary).statusAccessibilityHint,
            "Play today's daily challenge to start a streak"
        )

        let atRiskSummary = DailyChallengeBadgeSummary(
            activeStreak: 3,
            longestStreak: 5,
            totalCompletedDays: 8,
            highestDailyScore: 2048,
            isCompletedToday: false
        )
        XCTAssertEqual(DailyChallengeStatsCardView(summary: atRiskSummary).streakIconTintColor, .orange)
        XCTAssertEqual(
            DailyChallengeBadgeView(summary: atRiskSummary).statusAccessibilityHint,
            "Complete today's daily challenge to keep your streak alive"
        )

        let clearedSummary = DailyChallengeBadgeSummary(
            activeStreak: 4,
            longestStreak: 5,
            totalCompletedDays: 9,
            highestDailyScore: 2048,
            isCompletedToday: true
        )
        XCTAssertEqual(DailyChallengeStatsCardView(summary: clearedSummary).streakIconTintColor, .green)
        XCTAssertEqual(
            DailyChallengeBadgeView(summary: clearedSummary).statusAccessibilityHint,
            "Today's daily challenge is already cleared"
        )
    }
}
#endif
