import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class DailyChallengeStatsAccessibilityTests: XCTestCase {
    func testDailyChallengeStatsVisualAndVoiceOverStates() {
        let idleCard = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 2,
                totalCompletedDays: 4,
                highestDailyScore: 1024,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(idleCard.visualState, .idle)
        XCTAssertEqual(idleCard.accessibilityHint, "Complete today's daily challenge to start a streak")

        let streakCard = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 3,
                longestStreak: 5,
                totalCompletedDays: 10,
                highestDailyScore: 2048,
                isCompletedToday: false
            )
        )
        XCTAssertEqual(streakCard.visualState, .streakActive)
        XCTAssertEqual(streakCard.accessibilityHint, "Play today's daily challenge to keep your streak active")

        let completedCard = DailyChallengeStatsCardView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 4,
                longestStreak: 5,
                totalCompletedDays: 11,
                highestDailyScore: 4096,
                isCompletedToday: true
            )
        )
        XCTAssertEqual(completedCard.visualState, .completedToday)
        XCTAssertEqual(completedCard.accessibilityHint, "Today's daily challenge is complete. Return tomorrow to extend your streak")
        XCTAssertEqual(completedCard.content.accessibilityHint, "Today's daily challenge is complete. Return tomorrow to extend your streak")
        XCTAssertEqual(idleCard.content.accessibilityHint, "Complete today's daily challenge to build your streak")
    }
}
#endif
