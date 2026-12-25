import XCTest
@testable import PuzzleGameCore

final class GameHistoryNegativeScoreInvariantTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testNegativeScoresAreClampedToKeepRangeAndAverageConsistent() {
        let negativeOnly = [
            GameHistoryEntry(score: -100, highestTile: 64, boardSize: 4, mode: .classic, didWin: false)
        ]
        let singleView = GameHistorySummaryView(entries: negativeOnly)
        XCTAssertEqual(singleView.filteredLowestScore, 0)
        XCTAssertEqual(singleView.filteredBestScore, 0)
        XCTAssertEqual(singleView.filteredAverageScore, 0)
        XCTAssertEqual(singleView.filteredScoreRangeText, "Range 0 pts")

        let mixed = [
            GameHistoryEntry(score: -100, highestTile: 64, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 500, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        ]
        let mixedView = GameHistorySummaryView(entries: mixed)
        XCTAssertEqual(mixedView.filteredLowestScore, 0)
        XCTAssertEqual(mixedView.filteredAverageScore, 250)
        XCTAssertEqual(mixedView.filteredBestScore, 500)
        XCTAssertEqual(mixedView.filteredScoreRangeText, "Range 0–500 pts")
        XCTAssertLessThanOrEqual(mixedView.filteredLowestScore, mixedView.filteredAverageScore)
        XCTAssertLessThanOrEqual(mixedView.filteredAverageScore, mixedView.filteredBestScore)
    }
    #endif
}
