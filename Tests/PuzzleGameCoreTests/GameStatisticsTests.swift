import XCTest
@testable import PuzzleGameCore

final class GameStatisticsTests: XCTestCase {
    func testRecordGamesTracksTotalsWinRateHighsAndDailyCompletions() {
        var tracker = GameStatisticsTracker()
        XCTAssertFalse(tracker.snapshot.hasPlayedGames)
        XCTAssertEqual(tracker.snapshot.winRate, 0)
        XCTAssertEqual(tracker.snapshot.winPercentage, 0)

        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 1200,
                highestTile: 512,
                bestCombo: 3,
                didWin: false,
                isDailyChallenge: true
            )
        )
        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 4800,
                highestTile: 2048,
                bestCombo: 6,
                didWin: true,
                isDailyChallenge: false
            )
        )
        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 3600,
                highestTile: 1024,
                bestCombo: 4,
                didWin: true,
                isDailyChallenge: true
            )
        )

        XCTAssertTrue(tracker.snapshot.hasPlayedGames)
        XCTAssertEqual(tracker.snapshot.totalGamesPlayed, 3)
        XCTAssertEqual(tracker.snapshot.totalWins, 2)
        XCTAssertEqual(tracker.snapshot.winRate, 2.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(tracker.snapshot.winPercentage, 67)
        XCTAssertEqual(tracker.snapshot.bestScore, 4800)
        XCTAssertEqual(tracker.snapshot.highestTile, 2048)
        XCTAssertEqual(tracker.snapshot.bestCombo, 6)
        XCTAssertEqual(tracker.snapshot.dailyCompletions, 2)
        XCTAssertEqual(tracker.summaryText, "3 Games · 67% Win Rate · Best 4800 · Streak 2")

        tracker.reset()
        XCTAssertEqual(tracker.snapshot, GameStatisticsSnapshot())
    }

    func testSnapshotClampsNegativeValuesAndWinsToGamesPlayed() {
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 2,
            totalWins: 5,
            bestScore: -10,
            highestTile: -4,
            bestCombo: -1,
            dailyCompletions: -3
        )
        XCTAssertEqual(snapshot.totalGamesPlayed, 2)
        XCTAssertEqual(snapshot.totalWins, 2)
        XCTAssertEqual(snapshot.bestScore, 0)
        XCTAssertEqual(snapshot.highestTile, 0)
        XCTAssertEqual(snapshot.bestCombo, 0)
        XCTAssertEqual(snapshot.dailyCompletions, 0)
    }

    func testInMemoryAndUserDefaultsPersistenceRoundTrip() throws {
        var tracker = GameStatisticsTracker()
        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 2400,
                highestTile: 1024,
                bestCombo: 5,
                didWin: true,
                isDailyChallenge: true
            )
        )

        let memoryStore = InMemoryGameStatisticsStore()
        try memoryStore.save(tracker.snapshot)
        XCTAssertEqual(memoryStore.load(), tracker.snapshot)

        let suiteName = "GameStatisticsTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let defaultsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        XCTAssertEqual(defaultsStore.load(), GameStatisticsSnapshot())
        try defaultsStore.save(tracker.snapshot)
        XCTAssertEqual(defaultsStore.load(), tracker.snapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewMetricRowsReflectSnapshot() {
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 4,
            totalWins: 3,
            bestScore: 5120,
            highestTile: 2048,
            bestCombo: 7,
            dailyCompletions: 2
        )
        let view = GameStatisticsSummaryView(snapshot: snapshot)
        XCTAssertEqual(view.metricRows.count, 7)
        XCTAssertEqual(view.metricRows[0].value, "4")
        XCTAssertEqual(view.metricRows[2].value, "75%")
        XCTAssertEqual(view.metricRows[3].value, "5120")
        XCTAssertEqual(view.metricRows[6].value, "2")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testZeroGamesSnapshotNormalizesDerivedMetricsAndHistory() throws {
        let staleEntry = GameHistoryEntry(
            score: 1024,
            highestTile: 256,
            boardSize: 4,
            mode: .daily,
            didWin: true,
            bestCombo: 4,
            finishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 0,
            totalWins: 2,
            bestScore: 5120,
            highestTile: 2048,
            bestCombo: 7,
            dailyCompletions: 1,
            recentGames: [staleEntry]
        )
        XCTAssertEqual(snapshot, GameStatisticsSnapshot())
        XCTAssertEqual(GameStatisticsSummaryView(snapshot: snapshot).metricRows.map(\.value), ["0", "0", "0%", "0", "0", "0", "0"])
        XCTAssertEqual(GameStatisticsTracker(snapshot: snapshot).summaryText, "No games played yet")
        XCTAssertEqual(GameStatisticsSummaryView(snapshot: snapshot).shareSummaryText, "No games played yet")

        let malformedJSON = """
        {"totalGamesPlayed":0,"totalWins":1,"bestScore":999,"highestTile":512,"bestCombo":5,"dailyCompletions":1}
        """
        let decoded = try JSONDecoder().decode(GameStatisticsSnapshot.self, from: Data(malformedJSON.utf8))
        XCTAssertEqual(decoded, GameStatisticsSnapshot())
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewEmptyStateAndNormalizedAccessibilitySegments() {
        let emptyView = GameStatisticsSummaryView(snapshot: GameStatisticsSnapshot())
        XCTAssertEqual(emptyView.emptyStateText, "No games played yet")
        XCTAssertTrue(emptyView.displayedMetricRows.isEmpty)
        XCTAssertEqual(emptyView.shareSummaryText, GameStatisticsTracker().summaryText)
        XCTAssertEqual(emptyView.accessibilitySummary, "Statistics, no games played yet")

        let dailyWin = GameHistoryEntry(
            score: 2048,
            highestTile: 512,
            boardSize: 4,
            mode: .daily,
            didWin: true,
            bestCombo: 4,
            finishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let activeSnapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 1,
            totalWins: 1,
            bestScore: 2048,
            highestTile: 512,
            bestCombo: 4,
            dailyCompletions: 1,
            recentGames: [dailyWin]
        )
        let activeView = GameStatisticsSummaryView(snapshot: activeSnapshot)
        XCTAssertNil(activeView.emptyStateText)
        XCTAssertEqual(activeView.displayedMetricRows.count, activeView.metricRows.count)
        XCTAssertTrue(activeView.accessibilitySummary.contains("current win streak, 1 win"))
        XCTAssertTrue(activeView.accessibilitySummary.contains("recent daily challenge, 1 of 1 game won, 100%"))
    }
    #endif
}
