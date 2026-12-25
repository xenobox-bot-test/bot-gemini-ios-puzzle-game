import XCTest
@testable import PuzzleGameCore

final class GameHistoryScoreRangeTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilScoreRange() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertEqual(view.filteredLowestScore, 0)
        XCTAssertNil(view.filteredScoreRangeText)
        XCTAssertNil(view.filteredScoreRangeAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSingleAndEqualScoresUseCompactRangeText() {
        let singleEntry = [
            GameHistoryEntry(score: 1024, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
        let singleView = GameHistorySummaryView(entries: singleEntry)
        XCTAssertEqual(singleView.filteredLowestScore, 1024)
        XCTAssertEqual(singleView.filteredScoreRangeText, "Range 1024 pts")
        XCTAssertEqual(singleView.filteredScoreRangeAccessibilityText, "Filtered score range, 1024 points")

        let equalEntries = [
            GameHistoryEntry(score: 2048, highestTile: 2048, boardSize: 4, mode: .daily, didWin: true),
            GameHistoryEntry(score: 2048, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true)
        ]
        let equalView = GameHistorySummaryView(entries: equalEntries)
        XCTAssertEqual(equalView.filteredScoreRangeText, "Range 2048 pts")
        XCTAssertEqual(equalView.filteredScoreRangeAccessibilityText, "Filtered score range, 2048 points")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMixedAndFilteredScoresReportLowestToHighestRange() {
        let entries = [
            GameHistoryEntry(score: 400, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 3200, highestTile: 4096, boardSize: 5, mode: .daily, didWin: true)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredLowestScore, 400)
        XCTAssertEqual(allView.filteredScoreRangeText, "Range 400–3200 pts")
        XCTAssertEqual(allView.filteredScoreRangeAccessibilityText, "Filtered score range, 400 to 3200 points")

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredScoreRangeText, "Range 400–1800 pts")
        XCTAssertEqual(classicView.filteredScoreRangeAccessibilityText, "Filtered score range, 400 to 1800 points")

        let emptyEndless = GameHistorySummaryView(entries: entries, selectedFilter: .endless)
        XCTAssertNil(emptyEndless.filteredScoreRangeText)
        XCTAssertNil(emptyEndless.filteredScoreRangeAccessibilityText)
    }
    #endif
}
