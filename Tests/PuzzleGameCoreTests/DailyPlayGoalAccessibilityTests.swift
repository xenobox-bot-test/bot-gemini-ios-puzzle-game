import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class DailyPlayGoalAccessibilityTests: XCTestCase {
    func testDailyPlayGoalCardVisualAndVoiceOverStates() {
        let idleDay = DailyPlayGoalProgress(dayIdentifier: "2026-12-26")
        let idleCard = DailyPlayGoalCardView(snapshot: DailyPlayGoalSnapshot(currentDay: idleDay))
        XCTAssertEqual(idleCard.visualState, .idle)
        XCTAssertEqual(idleCard.accessibilityHint, "Play a game to start making progress on today's daily goal")

        let partialDay = DailyPlayGoalProgress(
            dayIdentifier: "2026-12-26",
            gamesPlayed: 1,
            scoreEarned: 1000,
            mergesMade: 10,
            isCompleted: false
        )
        let inProgressCard = DailyPlayGoalCardView(snapshot: DailyPlayGoalSnapshot(currentDay: partialDay))
        XCTAssertEqual(inProgressCard.visualState, .inProgress)
        XCTAssertEqual(inProgressCard.accessibilityHint, "Keep playing to finish today's remaining daily goal targets")

        let doneDay = DailyPlayGoalProgress(
            dayIdentifier: "2026-12-26",
            gamesPlayed: 3,
            scoreEarned: 2000,
            mergesMade: 40,
            isCompleted: true
        )
        let completedCard = DailyPlayGoalCardView(snapshot: DailyPlayGoalSnapshot(currentDay: doneDay, currentStreak: 2))
        XCTAssertEqual(completedCard.visualState, .completed)
        XCTAssertEqual(completedCard.accessibilityHint, "Daily goal completed. Return tomorrow to continue your streak")
    }

    func testSubPercentProgressTransitionsOutOfIdleState() {
        let highTarget = DailyPlayGoalTarget(gamesTarget: 3, scoreTarget: 10_000, mergesTarget: 40)
        let tinyProgressDay = DailyPlayGoalProgress(
            dayIdentifier: "2026-12-26",
            gamesPlayed: 0,
            scoreEarned: 4,
            mergesMade: 0,
            isCompleted: false
        )
        let card = DailyPlayGoalCardView(
            snapshot: DailyPlayGoalSnapshot(target: highTarget, currentDay: tinyProgressDay)
        )
        XCTAssertEqual(card.completionPercentage, 0)
        XCTAssertTrue(card.hasAnyProgress)
        XCTAssertEqual(card.visualState, .inProgress)
        XCTAssertEqual(card.accessibilityHint, "Keep playing to finish today's remaining daily goal targets")
    }

    func testDailyPlayGoalErrorBannerAccessibilityLabelAndHint() {
        let banner = DailyPlayGoalStoreErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilityLabel, "Daily goal storage error. \(DailyPlayGoalStoreError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore daily goal tracking")
    }
}
#endif
