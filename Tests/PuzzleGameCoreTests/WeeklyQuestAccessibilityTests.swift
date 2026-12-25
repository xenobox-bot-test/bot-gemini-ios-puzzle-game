import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class WeeklyQuestAccessibilityTests: XCTestCase {
    func testWeeklyQuestCardVisualAndVoiceOverStates() {
        let inProgressQuest = WeeklyQuestItem(
            id: "q1",
            title: "Score 1,000 points",
            metric: .scoreTotal,
            targetValue: 1000,
            rewardCoins: 50,
            progressValue: 400,
            isClaimed: false
        )
        let inProgressCard = WeeklyQuestCardView(
            snapshot: WeeklyQuestSnapshot(weekKey: "2026-W52", quests: [inProgressQuest])
        )
        XCTAssertEqual(inProgressCard.visualState, .inProgress)
        XCTAssertEqual(inProgressCard.claimableCount, 0)
        XCTAssertEqual(inProgressCard.accessibilitySummary, "Weekly quests: 0 of 1 completed")
        XCTAssertEqual(inProgressCard.accessibilityHint, "Complete weekly quest targets to earn coin rewards")

        let claimableQuest = WeeklyQuestItem(
            id: "q2",
            title: "Make 10 merges",
            metric: .mergeCount,
            targetValue: 10,
            rewardCoins: 40,
            progressValue: 10,
            isClaimed: false
        )
        let claimableCard = WeeklyQuestCardView(
            snapshot: WeeklyQuestSnapshot(weekKey: "2026-W52", quests: [inProgressQuest, claimableQuest])
        )
        XCTAssertEqual(claimableCard.visualState, .claimable)
        XCTAssertEqual(claimableCard.claimableCount, 1)
        XCTAssertEqual(claimableCard.accessibilitySummary, "Weekly quests: 1 of 2 completed, 1 reward ready to claim")
        XCTAssertEqual(claimableCard.accessibilityHint, "Use Claim to collect completed weekly quest rewards")

        let claimedQuest = WeeklyQuestItem(
            id: "q3",
            title: "Finish 2 games",
            metric: .gamesCompleted,
            targetValue: 2,
            rewardCoins: 60,
            progressValue: 2,
            isClaimed: true
        )
        let completedCard = WeeklyQuestCardView(
            snapshot: WeeklyQuestSnapshot(weekKey: "2026-W52", quests: [claimedQuest])
        )
        XCTAssertEqual(completedCard.visualState, .completed)
        XCTAssertEqual(completedCard.claimableCount, 0)
        XCTAssertEqual(completedCard.accessibilitySummary, "Weekly quests: all 1 quests completed and claimed")
        XCTAssertEqual(completedCard.accessibilityHint, "Return next week for new weekly quests")
    }

    func testWeeklyQuestErrorBannerAccessibilitySummary() {
        let banner = WeeklyQuestErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Weekly quests error: \(WeeklyQuestError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore weekly quests")
    }
}
#endif
