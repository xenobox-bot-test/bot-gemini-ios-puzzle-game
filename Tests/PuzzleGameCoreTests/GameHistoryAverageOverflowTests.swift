import XCTest
@testable import PuzzleGameCore

final class GameHistoryAverageOverflowTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredAverageScoreDoesNotOverflowWithMaxIntScores() {
        let entries = [
            GameHistoryEntry(score: Int.max, highestTile: 4096, boardSize: 4, mode: .endless, didWin: true),
            GameHistoryEntry(score: Int.max, highestTile: 4096, boardSize: 4, mode: .endless, didWin: true)
        ]

        let view = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(view.filteredAverageScore, Int.max)
        XCTAssertEqual(view.filteredBestScore, Int.max)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredAverageScoreHandlesLargeMixedScoresWithoutOverflow() {
        let halfMax = Int.max / 2
        let mixedOddEntries = [
            GameHistoryEntry(score: Int.max - 1, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 1, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        ]
        XCTAssertEqual(GameHistorySummaryView(entries: mixedOddEntries).filteredAverageScore, halfMax + 1)

        let mixedEvenEntries = [
            GameHistoryEntry(score: Int.max - 1, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 0, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        ]
        XCTAssertEqual(GameHistorySummaryView(entries: mixedEvenEntries).filteredAverageScore, halfMax)
    }
    #endif
}
