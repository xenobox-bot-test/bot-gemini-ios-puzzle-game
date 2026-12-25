import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class WeeklyLeaderboardAccessibilityTests: XCTestCase {
    func testWeeklyLeaderboardCardVisualAndVoiceOverStates() {
        let emptyCard = WeeklyLeaderboardCardView(
            snapshot: WeeklyLeaderboardSnapshot(weekIdentifier: "2026-W52", maxEntries: 2, entries: [])
        )
        XCTAssertEqual(emptyCard.visualState, .empty)
        XCTAssertEqual(emptyCard.accessibilityHint, "Finish a game to record your first score on this week's leaderboard")

        let first = WeeklyLeaderboardEntry(score: 1200, highestTile: 512, boardSize: .fourByFour, weekIdentifier: "2026-W52")
        let populatedCard = WeeklyLeaderboardCardView(
            snapshot: WeeklyLeaderboardSnapshot(weekIdentifier: "2026-W52", maxEntries: 2, entries: [first])
        )
        XCTAssertEqual(populatedCard.visualState, .populated)
        XCTAssertEqual(populatedCard.accessibilitySummary, "Weekly leaderboard, 2026-W52, 1 entry, best score 1200")
        XCTAssertEqual(populatedCard.accessibilityHint, "Beat your weekly scores to climb the ranking")

        let second = WeeklyLeaderboardEntry(score: 900, highestTile: 256, boardSize: .fourByFour, weekIdentifier: "2026-W52")
        let fullCard = WeeklyLeaderboardCardView(
            snapshot: WeeklyLeaderboardSnapshot(weekIdentifier: "2026-W52", maxEntries: 2, entries: [first, second])
        )
        XCTAssertEqual(fullCard.visualState, .full)
        XCTAssertTrue(fullCard.accessibilitySummary.contains("2 entries"))
        XCTAssertTrue(fullCard.accessibilitySummary.contains("leaderboard full"))
        XCTAssertEqual(fullCard.accessibilityHint, "Only your top 2 weekly scores are kept")
    }

    func testWeeklyLeaderboardErrorBannerAccessibilitySummary() {
        let banner = WeeklyLeaderboardErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Weekly leaderboard error: \(WeeklyLeaderboardStoreError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore weekly leaderboard")
    }
}
#endif
