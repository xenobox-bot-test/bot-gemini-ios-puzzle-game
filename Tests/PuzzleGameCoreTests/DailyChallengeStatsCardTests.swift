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
}
