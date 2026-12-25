import XCTest
@testable import PuzzleGameCore

final class GameHistoryFilteredSummaryTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 1200, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 3400, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 5000, highestTile: 4096, boardSize: 5, mode: .daily, didWin: true),
            GameHistoryEntry(score: 2100, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredSummaryReturnsNilWhenNoMatchingEntries() {
        let empty = GameHistorySummaryView(entries: sampleEntries(), selectedFilter: .endless)
        XCTAssertEqual(empty.filteredBestScore, 0)
        XCTAssertEqual(empty.filteredWinCount, 0)
        XCTAssertEqual(empty.filteredWinPercentage, 0)
        XCTAssertNil(empty.filteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredSummaryUpdatesPerModeAndBoardSizeFilter() {
        let entries = sampleEntries()

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredBestScore, 5000)
        XCTAssertEqual(allView.filteredWinCount, 2)
        XCTAssertEqual(allView.filteredWinPercentage, 50)
        XCTAssertEqual(allView.filteredSummaryText, "Best 5000 pts · 50% Win Rate")

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredBestScore, 3400)
        XCTAssertEqual(classicView.filteredWinCount, 1)
        XCTAssertEqual(classicView.filteredWinPercentage, 33)
        XCTAssertEqual(classicView.filteredSummaryText, "Best 3400 pts · 33% Win Rate")

        let dailyFiveView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .daily,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertEqual(dailyFiveView.filteredBestScore, 5000)
        XCTAssertEqual(dailyFiveView.filteredWinCount, 1)
        XCTAssertEqual(dailyFiveView.filteredWinPercentage, 100)
        XCTAssertEqual(dailyFiveView.filteredSummaryText, "Best 5000 pts · 100% Win Rate")
    }
    #endif
}
