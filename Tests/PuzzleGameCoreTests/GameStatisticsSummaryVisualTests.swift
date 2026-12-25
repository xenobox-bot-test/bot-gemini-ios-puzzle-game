import XCTest
@testable import PuzzleGameCore

final class GameStatisticsSummaryVisualTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyStatisticsHidesWinRateBarAndStreakIcon() {
        let view = GameStatisticsSummaryView(snapshot: GameStatisticsSnapshot())

        XCTAssertFalse(view.shouldShowWinRateBar)
        XCTAssertEqual(view.winRateProgress, 0)
        XCTAssertFalse(view.isWinStreakActive)
        XCTAssertEqual(view.winStreakSystemImage, "chart.line.uptrend.xyaxis")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testActiveStatisticsComputesWinRateProgressAndStreakIcon() {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let recent = [
            GameHistoryEntry(score: 4096, highestTile: 2048, didWin: true, bestCombo: 5, finishedAt: base.addingTimeInterval(300)),
            GameHistoryEntry(score: 2048, highestTile: 1024, didWin: false, bestCombo: 3, finishedAt: base.addingTimeInterval(200)),
            GameHistoryEntry(score: 5120, highestTile: 2048, didWin: true, bestCombo: 6, finishedAt: base.addingTimeInterval(100))
        ]
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 4,
            totalWins: 3,
            bestScore: 5120,
            highestTile: 2048,
            bestCombo: 6,
            dailyCompletions: 1,
            recentGames: recent
        )
        let view = GameStatisticsSummaryView(snapshot: snapshot)

        XCTAssertTrue(view.shouldShowWinRateBar)
        XCTAssertEqual(view.winRateProgress, 0.75, accuracy: 0.0001)
        XCTAssertTrue(view.isWinStreakActive)
        XCTAssertEqual(view.winStreakSystemImage, "flame.fill")
        XCTAssertEqual(view.winStreakBadgeText, "Win Streak: 1")
    }
    #endif
}
