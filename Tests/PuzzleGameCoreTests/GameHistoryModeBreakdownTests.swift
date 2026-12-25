import XCTest
@testable import PuzzleGameCore

final class GameHistoryModeBreakdownTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilModeBreakdown() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertNil(view.filteredModeBreakdownText)
        XCTAssertNil(view.filteredModeBreakdownAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testModeBreakdownCountsAllModesAndOmitsZeros() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 5, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .daily, didWin: true),
            GameHistoryEntry(score: 2400, highestTile: 4096, boardSize: 4, mode: .endless, didWin: true)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredModeBreakdownText, "Classic 2 · Daily 1 · Endless 1")
        XCTAssertEqual(
            allView.filteredModeBreakdownAccessibilityText,
            "Filtered modes, Classic 2 games, Daily 1 game, Endless 1 game"
        )

        let fourByFourView = GameHistorySummaryView(entries: entries, selectedBoardSizeFilter: .fourByFour)
        XCTAssertEqual(fourByFourView.filteredModeBreakdownText, "Classic 1 · Daily 1 · Endless 1")

        let fiveByFiveView = GameHistorySummaryView(entries: entries, selectedBoardSizeFilter: .fiveByFive)
        XCTAssertEqual(fiveByFiveView.filteredModeBreakdownText, "Classic 1")
        XCTAssertEqual(fiveByFiveView.filteredModeBreakdownAccessibilityText, "Filtered modes, Classic 1 game")

        let dailyView = GameHistorySummaryView(entries: entries, selectedFilter: .daily)
        XCTAssertEqual(dailyView.filteredModeBreakdownText, "Daily 1")

        let emptyEndlessFive = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .endless,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertNil(emptyEndlessFive.filteredModeBreakdownText)
        XCTAssertNil(emptyEndlessFive.filteredModeBreakdownAccessibilityText)
    }
    #endif
}
