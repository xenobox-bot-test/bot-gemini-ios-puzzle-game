import XCTest
@testable import PuzzleGameCore

final class GameStatisticsSummaryEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testZeroWinAndNoGameStatisticsBadgeStates() {
        let emptyView = GameStatisticsSummaryView(snapshot: GameStatisticsSnapshot())
        XCTAssertEqual(emptyView.clampedWinPercentage, 0)
        XCTAssertNil(emptyView.winRateBadgeText)
        XCTAssertEqual(emptyView.winRateProgress, 0)

        let zeroWinSnapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 5,
            totalWins: 0,
            bestScore: 512,
            highestTile: 128,
            bestCombo: 2,
            dailyCompletions: 0,
            recentGames: []
        )
        let zeroWinView = GameStatisticsSummaryView(snapshot: zeroWinSnapshot)
        XCTAssertEqual(zeroWinView.clampedWinPercentage, 0)
        XCTAssertEqual(zeroWinView.winRateBadgeText, "0% Win")
        XCTAssertEqual(zeroWinView.winRateProgress, 0)
        XCTAssertTrue(zeroWinView.shouldShowWinRateBar)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFullWinRateClampsAtOneHundredPercent() {
        let snapshot = GameStatisticsSnapshot(
            totalGamesPlayed: 3,
            totalWins: 9,
            bestScore: 6000,
            highestTile: 2048,
            bestCombo: 4,
            dailyCompletions: 1,
            recentGames: []
        )
        let view = GameStatisticsSummaryView(snapshot: snapshot)
        XCTAssertEqual(view.clampedWinPercentage, 100)
        XCTAssertEqual(view.winRateBadgeText, "100% Win")
        XCTAssertEqual(view.winRateProgress, 1.0, accuracy: 0.0001)
    }
    #endif
}
