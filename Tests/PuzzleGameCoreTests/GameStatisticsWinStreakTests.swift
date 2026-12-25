import XCTest
@testable import PuzzleGameCore

final class GameStatisticsWinStreakTests: XCTestCase {
    private func entry(didWin: Bool, secondsAgo: TimeInterval) -> GameHistoryEntry {
        GameHistoryEntry(
            score: didWin ? 2048 : 512,
            highestTile: didWin ? 2048 : 512,
            didWin: didWin,
            finishedAt: Date(timeIntervalSince1970: 1_700_000_000 - secondsAgo)
        )
    }

    func testWinStreaksForEmptyAllLossesAndSingleWin() {
        let empty = GameStatisticsSnapshot()
        XCTAssertEqual(empty.currentWinStreak, 0)
        XCTAssertEqual(empty.longestRecentWinStreak, 0)

        let lossesOnly = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 0,
            recentGames: [entry(didWin: false, secondsAgo: 10), entry(didWin: false, secondsAgo: 20)]
        )
        XCTAssertEqual(lossesOnly.currentWinStreak, 0)
        XCTAssertEqual(lossesOnly.longestRecentWinStreak, 0)

        let singleWin = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 1,
            recentGames: [entry(didWin: false, secondsAgo: 10), entry(didWin: true, secondsAgo: 20)]
        )
        XCTAssertEqual(singleWin.currentWinStreak, 0)
        XCTAssertEqual(singleWin.longestRecentWinStreak, 1)
    }

    func testWinStreaksSortUnsortedRecentGamesNewestFirst() {
        let unsorted = [
            entry(didWin: true, secondsAgo: 50),
            entry(didWin: true, secondsAgo: 10),
            entry(didWin: true, secondsAgo: 40),
            entry(didWin: false, secondsAgo: 30),
            entry(didWin: true, secondsAgo: 20),
            entry(didWin: true, secondsAgo: 60)
        ]
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 6,
            totalWins: 5,
            recentGames: unsorted
        )
        XCTAssertEqual(snapshot.currentWinStreak, 2)
        XCTAssertEqual(snapshot.longestRecentWinStreak, 3)
    }

    func testTrackerSummaryTextIncludesWinStreakVariants() {
        let emptyTracker = GameStatisticsTracker()
        XCTAssertEqual(emptyTracker.summaryText, "No games played yet")
        XCTAssertEqual(emptyTracker.summaryText, GameStatisticsSummaryView(snapshot: emptyTracker.snapshot).shareSummaryText)

        let singleLoss = GameStatisticsTracker(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 0,
                bestScore: 512,
                recentGames: [entry(didWin: false, secondsAgo: 10)]
            )
        )
        XCTAssertEqual(singleLoss.summaryText, "1 Game · Best 512")

        let singlePastWin = GameStatisticsTracker(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 2,
                totalWins: 1,
                bestScore: 2048,
                recentGames: [entry(didWin: false, secondsAgo: 10), entry(didWin: true, secondsAgo: 20)]
            )
        )
        XCTAssertEqual(singlePastWin.summaryText, "2 Games · 50% Win Rate · Best 2048")

        let activeMatchingBest = GameStatisticsTracker(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 3,
                totalWins: 2,
                bestScore: 4800,
                recentGames: [
                    entry(didWin: true, secondsAgo: 10),
                    entry(didWin: true, secondsAgo: 20),
                    entry(didWin: false, secondsAgo: 30)
                ]
            )
        )
        XCTAssertEqual(activeMatchingBest.summaryText, "3 Games · 67% Win Rate · Best 4800 · Streak 2")

        let activeBelowBest = GameStatisticsTracker(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 6,
                totalWins: 5,
                bestScore: 5120,
                recentGames: [
                    entry(didWin: true, secondsAgo: 10),
                    entry(didWin: true, secondsAgo: 20),
                    entry(didWin: false, secondsAgo: 30),
                    entry(didWin: true, secondsAgo: 40),
                    entry(didWin: true, secondsAgo: 50),
                    entry(didWin: true, secondsAgo: 60)
                ]
            )
        )
        XCTAssertEqual(activeBelowBest.summaryText, "6 Games · 83% Win Rate · Best 5120 · Streak 2 (Best 3)")

        let pastStreak = GameStatisticsTracker(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 4,
                totalWins: 3,
                bestScore: 3072,
                recentGames: [
                    entry(didWin: false, secondsAgo: 10),
                    entry(didWin: true, secondsAgo: 20),
                    entry(didWin: true, secondsAgo: 30),
                    entry(didWin: true, secondsAgo: 40)
                ]
            )
        )
        XCTAssertEqual(pastStreak.summaryText, "4 Games · 75% Win Rate · Best 3072 · Best Recent Streak 3")
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewWinStreakBadgeAndAccessibilityLabels() {
        let activeStreak = GameStatisticsSnapshot(
            totalGamesPlayed: 3,
            totalWins: 2,
            recentGames: [
                entry(didWin: true, secondsAgo: 10),
                entry(didWin: true, secondsAgo: 20),
                entry(didWin: false, secondsAgo: 30)
            ]
        )
        let activeView = GameStatisticsSummaryView(snapshot: activeStreak)
        XCTAssertEqual(activeView.winStreakBadgeText, "Win Streak: 2")
        XCTAssertEqual(activeView.winStreakAccessibilityLabel, "Current win streak, 2 wins")
        XCTAssertEqual(activeView.metricRows.count, 7)

        let singleActive = GameStatisticsSnapshot(
            totalGamesPlayed: 1,
            totalWins: 1,
            recentGames: [entry(didWin: true, secondsAgo: 10)]
        )
        let singleActiveView = GameStatisticsSummaryView(snapshot: singleActive)
        XCTAssertEqual(singleActiveView.winStreakBadgeText, "Win Streak: 1")
        XCTAssertEqual(singleActiveView.winStreakAccessibilityLabel, "Current win streak, 1 win")

        let pastStreak = GameStatisticsSnapshot(
            totalGamesPlayed: 4,
            totalWins: 3,
            recentGames: [
                entry(didWin: false, secondsAgo: 10),
                entry(didWin: true, secondsAgo: 20),
                entry(didWin: true, secondsAgo: 30),
                entry(didWin: true, secondsAgo: 40)
            ]
        )
        let pastView = GameStatisticsSummaryView(snapshot: pastStreak)
        XCTAssertEqual(pastView.winStreakBadgeText, "Best Recent Streak: 3")
        XCTAssertEqual(pastView.winStreakAccessibilityLabel, "Best recent win streak, 3 wins")

        let noBadgeView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 2,
                totalWins: 1,
                recentGames: [entry(didWin: false, secondsAgo: 10), entry(didWin: true, secondsAgo: 20)]
            )
        )
        XCTAssertNil(noBadgeView.winStreakBadgeText)
        XCTAssertNil(noBadgeView.winStreakAccessibilityLabel)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewAccessibilityAndShareSummariesIncludeWinStreaks() {
        let emptyView = GameStatisticsSummaryView(snapshot: GameStatisticsSnapshot())
        XCTAssertEqual(emptyView.accessibilitySummary, "Statistics, no games played yet")
        XCTAssertEqual(emptyView.shareSummaryText, "No games played yet")

        let singleWinView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 1,
                bestScore: 2048,
                highestTile: 2048,
                bestCombo: 4,
                dailyCompletions: 1,
                recentGames: [entry(didWin: true, secondsAgo: 10)]
            )
        )
        XCTAssertEqual(
            singleWinView.accessibilitySummary,
            "Statistics, 1 game, 1 win, 100% win rate, best score 2048, highest tile 2048, best combo 4, 1 daily completion, current win streak, 1 win"
        )
        XCTAssertEqual(
            singleWinView.shareSummaryText,
            "1 Game · 100% Win Rate · Best 2048 · Streak 1 · Highest Tile 2048 · Best Combo 4 · Daily 1"
        )

        let activeBelowBestView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 6,
                totalWins: 5,
                bestScore: 5120,
                highestTile: 2048,
                bestCombo: 6,
                dailyCompletions: 2,
                recentGames: [
                    entry(didWin: true, secondsAgo: 10),
                    entry(didWin: true, secondsAgo: 20),
                    entry(didWin: false, secondsAgo: 30),
                    entry(didWin: true, secondsAgo: 40),
                    entry(didWin: true, secondsAgo: 50),
                    entry(didWin: true, secondsAgo: 60)
                ]
            )
        )
        XCTAssertEqual(
            activeBelowBestView.accessibilitySummary,
            "Statistics, 6 games, 5 wins, 83% win rate, best score 5120, highest tile 2048, best combo 6, 2 daily completions, current win streak, 2 wins, best recent win streak, 3 wins"
        )
        XCTAssertEqual(
            activeBelowBestView.shareSummaryText,
            "6 Games · 83% Win Rate · Best 5120 · Streak 2 (Best 3) · Highest Tile 2048 · Best Combo 6 · Daily 2"
        )

        let pastStreakView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 4,
                totalWins: 3,
                bestScore: 3072,
                highestTile: 1024,
                bestCombo: 5,
                dailyCompletions: 0,
                recentGames: [
                    entry(didWin: false, secondsAgo: 10),
                    entry(didWin: true, secondsAgo: 20),
                    entry(didWin: true, secondsAgo: 30),
                    entry(didWin: true, secondsAgo: 40)
                ]
            )
        )
        XCTAssertEqual(
            pastStreakView.accessibilitySummary,
            "Statistics, 4 games, 3 wins, 75% win rate, best score 3072, highest tile 1024, best combo 5, best recent win streak, 3 wins"
        )
        XCTAssertEqual(
            pastStreakView.shareSummaryText,
            "4 Games · 75% Win Rate · Best 3072 · Best Recent Streak 3 · Highest Tile 1024 · Best Combo 5"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDecodedSnapshotWithZeroWinsOmitsStreakFromSummaries() throws {
        let encoded = try JSONEncoder().encode(
            [entry(didWin: true, secondsAgo: 10), entry(didWin: true, secondsAgo: 20)]
        )
        let recentJSON = String(decoding: encoded, as: UTF8.self)
        let rawJSON = "{\"totalGamesPlayed\":2,\"totalWins\":0,\"bestScore\":1024,\"recentGames\":\(recentJSON)}"
        let decoded = try JSONDecoder().decode(GameStatisticsSnapshot.self, from: Data(rawJSON.utf8))
        XCTAssertEqual(decoded.currentWinStreak, 0)
        XCTAssertEqual(decoded.longestRecentWinStreak, 0)
        let view = GameStatisticsSummaryView(snapshot: decoded)
        XCTAssertEqual(
            view.accessibilitySummary,
            "Statistics, 2 games, 0 wins, best score 1024"
        )
        XCTAssertEqual(
            view.shareSummaryText,
            "2 Games · Best 1024"
        )

        let tileOnlyView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 0,
                bestScore: 512,
                highestTile: 256,
                bestCombo: 0
            )
        )
        XCTAssertEqual(
            tileOnlyView.accessibilitySummary,
            "Statistics, 1 game, 0 wins, best score 512, highest tile 256"
        )
        XCTAssertEqual(
            tileOnlyView.shareSummaryText,
            "1 Game · Best 512 · Highest Tile 256"
        )

        let zeroScoreView = GameStatisticsSummaryView(
            snapshot: GameStatisticsSnapshot(
                totalGamesPlayed: 1,
                totalWins: 0,
                bestScore: 0
            )
        )
        XCTAssertEqual(zeroScoreView.accessibilitySummary, "Statistics, 1 game, 0 wins")
        XCTAssertEqual(zeroScoreView.shareSummaryText, "1 Game")
    }

    func testWinStreaksRespectTotalWinsInvariantAndEqualTimestampOrder() {
        let zeroWins = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 0,
            recentGames: [entry(didWin: true, secondsAgo: 10), entry(didWin: true, secondsAgo: 20)]
        )
        XCTAssertEqual(zeroWins.currentWinStreak, 0)
        XCTAssertEqual(zeroWins.longestRecentWinStreak, 0)

        let cappedToOneWin = GameStatisticsSnapshot(
            totalGamesPlayed: 3,
            totalWins: 1,
            recentGames: [
                entry(didWin: true, secondsAgo: 10),
                entry(didWin: true, secondsAgo: 20),
                entry(didWin: true, secondsAgo: 30)
            ]
        )
        XCTAssertEqual(cappedToOneWin.currentWinStreak, 1)
        XCTAssertEqual(cappedToOneWin.longestRecentWinStreak, 1)

        let sameDate = Date(timeIntervalSince1970: 1_700_000_000)
        let tiedEntries = [
            GameHistoryEntry(score: 2048, highestTile: 2048, didWin: true, finishedAt: sameDate),
            GameHistoryEntry(score: 512, highestTile: 512, didWin: false, finishedAt: sameDate),
            GameHistoryEntry(score: 2048, highestTile: 2048, didWin: true, finishedAt: sameDate)
        ]
        let tiedSnapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 3,
            totalWins: 2,
            recentGames: tiedEntries
        )
        XCTAssertEqual(tiedSnapshot.currentWinStreak, 1)
        XCTAssertEqual(tiedSnapshot.longestRecentWinStreak, 1)
    }
    #endif
}
