import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeBadgeEdgeCasesTests: XCTestCase {
    func testSingleDayStreakAndSkippedDayResetsActiveStreakOnly() {
        let day1 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_811_200))
        let day2 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        let day4 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_798_070_400))

        var stats = DailyChallengeStats()
        stats.recordCompletion(for: day1, score: 800, highestTile: 64)

        let singleDay = DailyChallengeBadgeSummary.from(stats: stats, asOf: day1)
        XCTAssertEqual(singleDay.activeStreak, 1)
        XCTAssertEqual(singleDay.longestStreak, 1)
        XCTAssertEqual(singleDay.badgeText, "1d streak")
        XCTAssertEqual(singleDay.statusText, "Today cleared")

        let nextDayOpen = DailyChallengeBadgeSummary.from(stats: stats, asOf: day2)
        XCTAssertEqual(nextDayOpen.activeStreak, 1)
        XCTAssertFalse(nextDayOpen.isCompletedToday)
        XCTAssertEqual(nextDayOpen.statusText, "Today open")

        let afterGap = DailyChallengeBadgeSummary.from(stats: stats, asOf: day4)
        XCTAssertEqual(afterGap.activeStreak, 0)
        XCTAssertEqual(afterGap.longestStreak, 1)
        XCTAssertEqual(afterGap.totalCompletedDays, 1)
        XCTAssertEqual(afterGap.highestDailyScore, 800)
        XCTAssertEqual(afterGap.badgeText, "No streak")
        XCTAssertEqual(afterGap.detailText, "Best 1d · 1 done")
    }

    func testDuplicateSameDayCompletionKeepsCountAndRetainsMaxScore() {
        let day = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: day, score: 1500, highestTile: 128)
        stats.recordCompletion(for: day, score: 900, highestTile: 64)
        stats.recordCompletion(for: day, score: 2200, highestTile: 256)

        let summary = DailyChallengeBadgeSummary.from(stats: stats, asOf: day)
        XCTAssertEqual(summary.activeStreak, 1)
        XCTAssertEqual(summary.longestStreak, 1)
        XCTAssertEqual(summary.totalCompletedDays, 1)
        XCTAssertEqual(summary.highestDailyScore, 2200)
        XCTAssertTrue(summary.isCompletedToday)
    }

    func testLongConsecutiveStreakFormatsSummaryStrings() {
        let baseTimestamp: TimeInterval = 1_797_811_200
        var stats = DailyChallengeStats()
        var lastSeed = DailyChallengeSeed(date: Date(timeIntervalSince1970: baseTimestamp))

        for offset in 0..<10 {
            let seed = DailyChallengeSeed(date: Date(timeIntervalSince1970: baseTimestamp + Double(offset * 86_400)))
            stats.recordCompletion(for: seed, score: 1000 + offset * 100, highestTile: 128)
            lastSeed = seed
        }

        let summary = DailyChallengeBadgeSummary.from(stats: stats, asOf: lastSeed)
        XCTAssertEqual(summary.activeStreak, 10)
        XCTAssertEqual(summary.longestStreak, 10)
        XCTAssertEqual(summary.totalCompletedDays, 10)
        XCTAssertEqual(summary.highestDailyScore, 1900)
        XCTAssertEqual(summary.badgeText, "10d streak")
        XCTAssertEqual(summary.detailText, "Best 10d · 10 done")
        XCTAssertEqual(summary.statusText, "Today cleared")
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBadgeViewAndScreenPreserveSummaryAcrossThemeSwitches() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 5,
            longestStreak: 9,
            totalCompletedDays: 14,
            highestDailyScore: 5120,
            isCompletedToday: true
        )
        let defaultBadge = DailyChallengeBadgeView(summary: summary)
        XCTAssertEqual(defaultBadge.palette, .forTheme(.classic))

        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let themedBadge = DailyChallengeBadgeView(summary: summary, palette: palette)
            XCTAssertEqual(themedBadge.palette, palette)
            XCTAssertEqual(themedBadge.summary, summary)
        }

        let gameViewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(store: InMemoryGameStateStore(), generator: SeededGenerator(seed: 1701))
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(
            viewModel: gameViewModel,
            settingsViewModel: settingsViewModel,
            dailyBadgeSummary: summary
        )
        settingsViewModel.send(.selectTheme(.highContrast))
        XCTAssertEqual(screen.activePalette, .forTheme(.highContrast))
        XCTAssertEqual(screen.dailyBadgeSummary, summary)
    }
    #endif
}
