import XCTest
@testable import PuzzleGameCore

final class GameHistoryOrderingBugTests: XCTestCase {
    func testZeroMaxHistoryCountClearsExistingRecentGames() {
        let existing = GameHistoryEntry(
            score: 1200,
            highestTile: 512,
            boardSize: 4,
            mode: .classic,
            didWin: false,
            bestCombo: 2,
            finishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        var snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 1,
            totalWins: 0,
            bestScore: 1200,
            highestTile: 512,
            bestCombo: 2,
            dailyCompletions: 0,
            recentGames: [existing]
        )

        snapshot.apply(
            GameStatisticsRecordInput(
                score: 2048,
                highestTile: 2048,
                bestCombo: 4,
                didWin: true,
                finishedAt: Date(timeIntervalSince1970: 1_700_000_100)
            ),
            maxHistoryCount: 0
        )

        XCTAssertEqual(snapshot.totalGamesPlayed, 2)
        XCTAssertTrue(snapshot.recentGames.isEmpty)
    }

    func testOutOfOrderFinishedAtKeepsNewestEntriesWhenCapped() {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = GameStatisticsSnapshot()

        snapshot.apply(
            GameStatisticsRecordInput(
                score: 3000,
                highestTile: 2048,
                didWin: true,
                finishedAt: baseDate.addingTimeInterval(300)
            ),
            maxHistoryCount: 2
        )
        snapshot.apply(
            GameStatisticsRecordInput(
                score: 1000,
                highestTile: 512,
                didWin: false,
                finishedAt: baseDate.addingTimeInterval(100)
            ),
            maxHistoryCount: 2
        )
        snapshot.apply(
            GameStatisticsRecordInput(
                score: 2000,
                highestTile: 1024,
                didWin: false,
                finishedAt: baseDate.addingTimeInterval(200)
            ),
            maxHistoryCount: 2
        )

        XCTAssertEqual(snapshot.recentGames.count, 2)
        XCTAssertEqual(snapshot.recentGames.map(\.score), [3000, 2000])
    }

    func testEqualTimestampsPreserveMostRecentlyRecordedFirst() {
        let sameDate = Date(timeIntervalSince1970: 1_700_000_500)
        var snapshot = GameStatisticsSnapshot()

        snapshot.apply(
            GameStatisticsRecordInput(score: 1111, highestTile: 512, didWin: false, finishedAt: sameDate),
            maxHistoryCount: 2
        )
        snapshot.apply(
            GameStatisticsRecordInput(score: 2222, highestTile: 1024, didWin: false, finishedAt: sameDate),
            maxHistoryCount: 2
        )
        snapshot.apply(
            GameStatisticsRecordInput(score: 3333, highestTile: 2048, didWin: true, finishedAt: sameDate),
            maxHistoryCount: 2
        )

        XCTAssertEqual(snapshot.recentGames.map(\.score), [3333, 2222])
    }

    func testOverTwentyGamesKeepsExactlyTwentyNewestEntries() {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = GameStatisticsSnapshot()

        for index in 1...25 {
            snapshot.apply(
                GameStatisticsRecordInput(
                    score: index * 100,
                    highestTile: 512,
                    didWin: index % 2 == 0,
                    finishedAt: baseDate.addingTimeInterval(Double(index * 10))
                )
            )
        }

        XCTAssertEqual(snapshot.totalGamesPlayed, 25)
        XCTAssertEqual(snapshot.recentGames.count, GameStatisticsSnapshot.defaultMaxHistoryCount)
        XCTAssertEqual(snapshot.recentGames.first?.score, 2500)
        XCTAssertEqual(snapshot.recentGames.last?.score, 600)
    }
}
