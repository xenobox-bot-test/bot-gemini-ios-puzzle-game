import XCTest
@testable import PuzzleGameCore

final class GameHistoryFilteredSummaryTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 1200, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2),
            GameHistoryEntry(score: 3400, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 6),
            GameHistoryEntry(score: 5000, highestTile: 4096, boardSize: 5, mode: .daily, didWin: true, bestCombo: 8),
            GameHistoryEntry(score: 2100, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false, bestCombo: 4)
        ]
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredSummaryReturnsNilWhenNoMatchingEntries() {
        let empty = GameHistorySummaryView(entries: sampleEntries(), selectedFilter: .endless)
        XCTAssertEqual(empty.filteredBestScore, 0)
        XCTAssertEqual(empty.filteredAverageScore, 0)
        XCTAssertEqual(empty.filteredWinCount, 0)
        XCTAssertEqual(empty.filteredWinPercentage, 0)
        XCTAssertEqual(empty.filteredHighestTile, 0)
        XCTAssertEqual(empty.filteredBestCombo, 0)
        XCTAssertNil(empty.filteredSummaryText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFilteredSummaryUpdatesPerModeAndBoardSizeFilter() {
        let entries = sampleEntries()

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredBestScore, 5000)
        XCTAssertEqual(allView.filteredAverageScore, 2925)
        XCTAssertEqual(allView.filteredWinCount, 2)
        XCTAssertEqual(allView.filteredWinPercentage, 50)
        XCTAssertEqual(allView.filteredHighestTile, 4096)
        XCTAssertEqual(allView.filteredBestCombo, 8)
        XCTAssertEqual(
            allView.filteredSummaryText,
            "Best 5000 pts · Avg 2925 pts · 50% Win Rate · Max 4096 · Combo 8"
        )

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredBestScore, 3400)
        XCTAssertEqual(classicView.filteredAverageScore, 2233)
        XCTAssertEqual(classicView.filteredWinCount, 1)
        XCTAssertEqual(classicView.filteredWinPercentage, 33)
        XCTAssertEqual(classicView.filteredHighestTile, 2048)
        XCTAssertEqual(classicView.filteredBestCombo, 6)
        XCTAssertEqual(
            classicView.filteredSummaryText,
            "Best 3400 pts · Avg 2233 pts · 33% Win Rate · Max 2048 · Combo 6"
        )

        let dailyFiveView = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .daily,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertEqual(dailyFiveView.filteredBestScore, 5000)
        XCTAssertEqual(dailyFiveView.filteredAverageScore, 5000)
        XCTAssertEqual(dailyFiveView.filteredWinCount, 1)
        XCTAssertEqual(dailyFiveView.filteredWinPercentage, 100)
        XCTAssertEqual(dailyFiveView.filteredHighestTile, 4096)
        XCTAssertEqual(dailyFiveView.filteredBestCombo, 8)
        XCTAssertEqual(
            dailyFiveView.filteredSummaryText,
            "Best 5000 pts · Avg 5000 pts · 100% Win Rate · Max 4096 · Combo 8"
        )
    }
    #endif
}
