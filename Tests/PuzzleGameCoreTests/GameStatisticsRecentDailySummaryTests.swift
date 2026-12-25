import XCTest
@testable import PuzzleGameCore

final class GameStatisticsRecentDailySummaryTests: XCTestCase {
    private func makeEntry(mode: GameHistoryMode, didWin: Bool, secondsAgo: TimeInterval) -> GameHistoryEntry {
        GameHistoryEntry(
            score: didWin ? 2048 : 512,
            highestTile: didWin ? 2048 : 512,
            mode: mode,
            didWin: didWin,
            finishedAt: Date(timeIntervalSince1970: 1_700_000_000 - secondsAgo)
        )
    }

    func testRecentDailyStatsIgnoreNonDailyModesAndClampToTotalWins() {
        let empty = GameStatisticsSnapshot()
        XCTAssertEqual(empty.recentDailyGamesCount, 0)
        XCTAssertEqual(empty.recentDailyWinsCount, 0)
        XCTAssertNil(empty.recentDailyWinPercentage)

        let classicOnly = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 1,
            recentGames: [
                makeEntry(mode: .classic, didWin: true, secondsAgo: 10),
                makeEntry(mode: .endless, didWin: false, secondsAgo: 20)
            ]
        )
        XCTAssertEqual(classicOnly.recentDailyGamesCount, 0)
        XCTAssertEqual(classicOnly.recentDailyWinsCount, 0)
        XCTAssertNil(classicOnly.recentDailyWinPercentage)

        let mixed = GameStatisticsSnapshot(
            totalGamesPlayed: 4,
            totalWins: 2,
            dailyCompletions: 3,
            recentGames: [
                makeEntry(mode: .daily, didWin: true, secondsAgo: 10),
                makeEntry(mode: .daily, didWin: false, secondsAgo: 20),
                makeEntry(mode: .daily, didWin: true, secondsAgo: 30),
                makeEntry(mode: .classic, didWin: false, secondsAgo: 40)
            ]
        )
        XCTAssertEqual(mixed.recentDailyGamesCount, 3)
        XCTAssertEqual(mixed.recentDailyWinsCount, 2)
        XCTAssertEqual(mixed.recentDailyWinPercentage, 67)

        let zeroWins = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 0,
            dailyCompletions: 2,
            recentGames: [
                makeEntry(mode: .daily, didWin: true, secondsAgo: 10),
                makeEntry(mode: .daily, didWin: true, secondsAgo: 20)
            ]
        )
        XCTAssertEqual(zeroWins.recentDailyGamesCount, 2)
        XCTAssertEqual(zeroWins.recentDailyWinsCount, 0)
        XCTAssertEqual(zeroWins.recentDailyWinPercentage, 0)

        let clampedDaily = GameStatisticsSnapshot(
            totalGamesPlayed: 1,
            totalWins: 1,
            dailyCompletions: 4,
            recentGames: [
                makeEntry(mode: .daily, didWin: true, secondsAgo: 10),
                makeEntry(mode: .daily, didWin: true, secondsAgo: 20)
            ]
        )
        XCTAssertEqual(clampedDaily.dailyCompletions, 1)
        XCTAssertEqual(clampedDaily.recentDailyGamesCount, 1)
        XCTAssertEqual(clampedDaily.recentDailyWinsCount, 1)
        XCTAssertEqual(clampedDaily.recentDailyWinPercentage, 100)

        let zeroDailyCompletions = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 2,
            dailyCompletions: 0,
            recentGames: [makeEntry(mode: .daily, didWin: true, secondsAgo: 10)]
        )
        XCTAssertEqual(zeroDailyCompletions.recentDailyGamesCount, 0)
        XCTAssertEqual(zeroDailyCompletions.recentDailyWinsCount, 0)
        XCTAssertNil(zeroDailyCompletions.recentDailyWinPercentage)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewIncludesRecentDailySummaryInLabelsAndShareText() {
        let noDailyView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 1,
                bestScore: 2048,
                recentGames: [makeEntry(mode: .classic, didWin: true, secondsAgo: 10)]
            )
        )
        XCTAssertNil(noDailyView.recentDailySummaryText)
        XCTAssertNil(noDailyView.recentDailyAccessibilityLabel)

        let singleDailyView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 1,
                bestScore: 3072,
                highestTile: 2048,
                bestCombo: 5,
                dailyCompletions: 1,
                recentGames: [makeEntry(mode: .daily, didWin: true, secondsAgo: 10)]
            )
        )
        XCTAssertEqual(singleDailyView.recentDailySummaryText, "Daily Recent: 1/1 won (100%)")
        XCTAssertEqual(singleDailyView.recentDailyAccessibilityLabel, "Recent daily challenge, 1 of 1 game won, 100%")
        XCTAssertEqual(singleDailyView.metricRows.count, 7)
        XCTAssertEqual(
            singleDailyView.accessibilitySummary,
            "Statistics, 1 game, 1 win, 100% win rate, best score 3072, highest tile 2048, best combo 5, 1 daily completion, current win streak, 1 win, recent daily challenge, 1 of 1 game won, 100%"
        )
        XCTAssertEqual(
            singleDailyView.shareSummaryText,
            "1 Game · 100% Win Rate · Best 3072 · Streak 1 · Highest Tile 2048 · Best Combo 5 · Daily 1 · Daily Won 1/1 (100%)"
        )

        let mixedDailyView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 3,
                totalWins: 1,
                bestScore: 2560,
                highestTile: 2048,
                bestCombo: 4,
                dailyCompletions: 2,
                recentGames: [
                    makeEntry(mode: .daily, didWin: false, secondsAgo: 10),
                    makeEntry(mode: .daily, didWin: true, secondsAgo: 20),
                    makeEntry(mode: .classic, didWin: false, secondsAgo: 30)
                ]
            )
        )
        XCTAssertEqual(mixedDailyView.recentDailySummaryText, "Daily Recent: 1/2 won (50%)")
        XCTAssertEqual(mixedDailyView.recentDailyAccessibilityLabel, "Recent daily challenge, 1 of 2 games won, 50%")
        XCTAssertTrue(mixedDailyView.shareSummaryText.hasSuffix("Daily Won 1/2 (50%)"))

        let zeroWinDailyView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 2,
                totalWins: 0,
                bestScore: 1024,
                highestTile: 512,
                bestCombo: 3,
                dailyCompletions: 2,
                recentGames: [
                    makeEntry(mode: .daily, didWin: false, secondsAgo: 10),
                    makeEntry(mode: .daily, didWin: false, secondsAgo: 20)
                ]
            )
        )
        XCTAssertEqual(zeroWinDailyView.recentDailySummaryText, "Daily Recent: 2 played, 0 won")
        XCTAssertEqual(zeroWinDailyView.recentDailyAccessibilityLabel, "Recent daily challenge, 2 games played, no wins yet")
        XCTAssertTrue(zeroWinDailyView.accessibilitySummary.hasSuffix(", recent daily challenge, 2 games played, no wins yet"))
        XCTAssertTrue(zeroWinDailyView.shareSummaryText.hasSuffix("· Daily Played 2 (0 won)"))
    }
    #endif
}
