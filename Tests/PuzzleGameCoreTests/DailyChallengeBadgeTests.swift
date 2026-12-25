import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeBadgeTests: XCTestCase {
    func testEmptyStatsProducesZeroStreakSummary() {
        let seed = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        let summary = DailyChallengeBadgeSummary.from(stats: DailyChallengeStats(), asOf: seed)
        XCTAssertEqual(summary.activeStreak, 0)
        XCTAssertEqual(summary.longestStreak, 0)
        XCTAssertEqual(summary.totalCompletedDays, 0)
        XCTAssertEqual(summary.highestDailyScore, 0)
        XCTAssertFalse(summary.isCompletedToday)
        XCTAssertEqual(summary.badgeText, "No streak")
        XCTAssertEqual(summary.statusText, "Today open")
        XCTAssertEqual(summary.detailText, "Best 0d · 0 done")
    }

    func testActiveStreakAndTodayCompletionAreMappedFromStats() {
        let day1 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_811_200))
        let day2 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        let day3 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_984_000))

        var stats = DailyChallengeStats()
        stats.recordCompletion(for: day1, score: 1200, highestTile: 128)
        stats.recordCompletion(for: day2, score: 2400, highestTile: 256)

        let summaryBeforeToday = DailyChallengeBadgeSummary.from(stats: stats, asOf: day3)
        XCTAssertEqual(summaryBeforeToday.activeStreak, 2)
        XCTAssertEqual(summaryBeforeToday.longestStreak, 2)
        XCTAssertEqual(summaryBeforeToday.totalCompletedDays, 2)
        XCTAssertEqual(summaryBeforeToday.highestDailyScore, 2400)
        XCTAssertFalse(summaryBeforeToday.isCompletedToday)
        XCTAssertEqual(summaryBeforeToday.badgeText, "2d streak")
        XCTAssertEqual(summaryBeforeToday.statusText, "Today open")

        stats.recordCompletion(for: day3, score: 3100, highestTile: 512)
        let summaryAfterToday = DailyChallengeBadgeSummary.from(stats: stats, asOf: day3)
        XCTAssertEqual(summaryAfterToday.activeStreak, 3)
        XCTAssertTrue(summaryAfterToday.isCompletedToday)
        XCTAssertEqual(summaryAfterToday.highestDailyScore, 3100)
        XCTAssertEqual(summaryAfterToday.badgeText, "3d streak")
        XCTAssertEqual(summaryAfterToday.statusText, "Today cleared")
        XCTAssertEqual(summaryAfterToday.detailText, "Best 3d · 3 done")
    }

    func testNegativeValuesAreClampedInSummaryInitializer() {
        let summary = DailyChallengeBadgeSummary(
            activeStreak: -2,
            longestStreak: -5,
            totalCompletedDays: -1,
            highestDailyScore: -100,
            isCompletedToday: false
        )
        XCTAssertEqual(summary.activeStreak, 0)
        XCTAssertEqual(summary.longestStreak, 0)
        XCTAssertEqual(summary.totalCompletedDays, 0)
        XCTAssertEqual(summary.highestDailyScore, 0)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleGameScreenAcceptsOptionalDailyBadgeSummary() {
        let coordinator = PuzzleGameCoordinator(store: InMemoryGameStateStore(), generator: SeededGenerator(seed: 1601))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        let screenWithoutBadge = PuzzleGameScreen(viewModel: viewModel)
        XCTAssertNil(screenWithoutBadge.dailyBadgeSummary)

        let summary = DailyChallengeBadgeSummary(
            activeStreak: 4,
            longestStreak: 7,
            totalCompletedDays: 12,
            highestDailyScore: 4096,
            isCompletedToday: true
        )
        let screenWithBadge = PuzzleGameScreen(viewModel: viewModel, dailyBadgeSummary: summary)
        XCTAssertEqual(screenWithBadge.dailyBadgeSummary, summary)

        let badgeView = DailyChallengeBadgeView(summary: summary, palette: .forTheme(.dark))
        XCTAssertEqual(badgeView.summary, summary)
        XCTAssertEqual(badgeView.palette, .forTheme(.dark))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDailyChallengeBadgeViewShowsCompletionIcon() {
        let cleared = DailyChallengeBadgeSummary(
            activeStreak: 3,
            longestStreak: 5,
            totalCompletedDays: 8,
            highestDailyScore: 2048,
            isCompletedToday: true
        )
        XCTAssertEqual(DailyChallengeBadgeView(summary: cleared).statusSystemImageName, "checkmark.circle.fill")

        let open = DailyChallengeBadgeSummary(
            activeStreak: 0,
            longestStreak: 5,
            totalCompletedDays: 8,
            highestDailyScore: 2048,
            isCompletedToday: false
        )
        XCTAssertEqual(DailyChallengeBadgeView(summary: open).statusSystemImageName, "circle")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDailyChallengeBadgeSummaryNormalizesImpossibleInvariants() {
        let inconsistent = DailyChallengeBadgeSummary(
            activeStreak: 5,
            longestStreak: 2,
            totalCompletedDays: 1,
            highestDailyScore: 1500,
            isCompletedToday: true
        )
        XCTAssertEqual(inconsistent.activeStreak, 5)
        XCTAssertEqual(inconsistent.longestStreak, 5)
        XCTAssertEqual(inconsistent.totalCompletedDays, 5)
        XCTAssertTrue(inconsistent.isCompletedToday)
        XCTAssertEqual(DailyChallengeBadgeView(summary: inconsistent).statusSystemImageName, "checkmark.circle.fill")

        let zeroDays = DailyChallengeBadgeSummary(
            activeStreak: 0,
            longestStreak: 0,
            totalCompletedDays: 0,
            highestDailyScore: 900,
            isCompletedToday: true
        )
        XCTAssertEqual(zeroDays.highestDailyScore, 0)
        XCTAssertFalse(zeroDays.isCompletedToday)
        XCTAssertEqual(DailyChallengeBadgeView(summary: zeroDays).statusSystemImageName, "circle")
    }
    #endif

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBadgeHighlightsCompletedAndStreakAtRiskStates() {
        let idle = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 0,
                longestStreak: 0,
                totalCompletedDays: 0,
                highestDailyScore: 0,
                isCompletedToday: false
            )
        )
        XCTAssertFalse(idle.isStreakAtRisk)
        XCTAssertEqual(idle.statusTintColor, .secondary)
        XCTAssertEqual(idle.statusBorderOpacity, 0.0, accuracy: 0.0001)

        let atRisk = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 4,
                longestStreak: 6,
                totalCompletedDays: 10,
                highestDailyScore: 2048,
                isCompletedToday: false
            )
        )
        XCTAssertTrue(atRisk.isStreakAtRisk)
        XCTAssertEqual(atRisk.statusTintColor, .orange)
        XCTAssertEqual(atRisk.statusBorderOpacity, 0.65, accuracy: 0.0001)

        let cleared = DailyChallengeBadgeView(
            summary: DailyChallengeBadgeSummary(
                activeStreak: 5,
                longestStreak: 6,
                totalCompletedDays: 11,
                highestDailyScore: 4096,
                isCompletedToday: true
            )
        )
        XCTAssertFalse(cleared.isStreakAtRisk)
        XCTAssertEqual(cleared.statusTintColor, .green)
        XCTAssertEqual(cleared.statusBorderOpacity, 0.5, accuracy: 0.0001)
        _ = idle.body
        _ = atRisk.body
        _ = cleared.body
    }
    #endif
}
