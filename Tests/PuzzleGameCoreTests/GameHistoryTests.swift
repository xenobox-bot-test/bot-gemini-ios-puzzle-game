import XCTest
@testable import PuzzleGameCore

final class GameHistoryTests: XCTestCase {
    func testRecentGamesPrependsNewestAndCapsAtMaxHistoryCount() {
        var tracker = GameStatisticsTracker(maxHistoryCount: 2)
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)

        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 1000,
                highestTile: 512,
                bestCombo: 2,
                didWin: false,
                isDailyChallenge: false,
                boardSize: 4,
                isEndlessMode: false,
                finishedAt: baseDate
            )
        )
        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 2500,
                highestTile: 2048,
                bestCombo: 5,
                didWin: true,
                isDailyChallenge: true,
                boardSize: 5,
                isEndlessMode: false,
                finishedAt: baseDate.addingTimeInterval(60)
            )
        )
        tracker.recordGame(
            GameStatisticsRecordInput(
                score: 5200,
                highestTile: 4096,
                bestCombo: 8,
                didWin: true,
                isDailyChallenge: false,
                boardSize: 4,
                isEndlessMode: true,
                finishedAt: baseDate.addingTimeInterval(120)
            )
        )

        XCTAssertEqual(tracker.snapshot.totalGamesPlayed, 3)
        XCTAssertEqual(tracker.snapshot.recentGames.count, 2)
        XCTAssertEqual(tracker.snapshot.recentGames[0].mode, .endless)
        XCTAssertEqual(tracker.snapshot.recentGames[0].score, 5200)
        XCTAssertEqual(tracker.snapshot.recentGames[1].mode, .daily)
        XCTAssertEqual(tracker.snapshot.recentGames[1].boardSize, 5)
        XCTAssertEqual(
            tracker.snapshot.recentGames[0].summaryLine,
            "Endless · 4×4 · Win · 5200 pts · Max 4096 · Combo 8"
        )
    }

    func testLegacyStatisticsSnapshotJSONDecodesWithEmptyHistory() throws {
        let legacyJSON = """
        {
          "totalGamesPlayed": 4,
          "totalWins": 3,
          "bestScore": 4096,
          "highestTile": 2048,
          "bestCombo": 6,
          "dailyCompletions": 1
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(GameStatisticsSnapshot.self, from: legacyJSON)
        XCTAssertEqual(decoded.totalGamesPlayed, 4)
        XCTAssertEqual(decoded.totalWins, 3)
        XCTAssertEqual(decoded.bestScore, 4096)
        XCTAssertTrue(decoded.recentGames.isEmpty)
    }

    func testUserDefaultsStorePersistsRecentHistoryAndCoordinatorRecordsBoardMetadata() throws {
        let suiteName = "GameHistoryTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let statisticsStore = UserDefaultsGameStatisticsStore(userDefaults: defaults)
        let stateStore = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0]
        ], score: 3200)
        try stateStore.save(GameSession(board: wonBoard, bestScore: 3200))

        let coordinator = PuzzleGameCoordinator(
            store: stateStore,
            generator: SeededGenerator(seed: 131),
            statisticsStore: statisticsStore
        )

        XCTAssertEqual(coordinator.statisticsSnapshot.recentGames.count, 1)
        let entry = coordinator.statisticsSnapshot.recentGames[0]
        XCTAssertEqual(entry.score, 3200)
        XCTAssertEqual(entry.highestTile, 2048)
        XCTAssertEqual(entry.boardSize, 5)
        XCTAssertEqual(entry.mode, .classic)
        XCTAssertTrue(entry.didWin)
        XCTAssertEqual(statisticsStore.load().recentGames, coordinator.statisticsSnapshot.recentGames)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGameHistorySummaryViewDisplaysEntriesAndEmptyState() {
        let emptyView = GameHistorySummaryView(entries: [])
        XCTAssertEqual(emptyView.emptyStateText, "No games played yet")
        XCTAssertTrue(emptyView.displayedLines.isEmpty)

        let entry = GameHistoryEntry(
            score: 2048,
            highestTile: 2048,
            boardSize: 4,
            mode: .daily,
            didWin: true,
            bestCombo: 4
        )
        let view = GameHistorySummaryView(entries: [entry])
        XCTAssertEqual(view.displayedLines, ["Daily · 4×4 · Win · 2048 pts · Max 2048 · Combo 4"])
    }
    #endif
}
