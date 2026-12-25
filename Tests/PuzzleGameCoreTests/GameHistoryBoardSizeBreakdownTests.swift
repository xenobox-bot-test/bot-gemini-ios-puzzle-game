import XCTest
@testable import PuzzleGameCore

final class GameHistoryBoardSizeBreakdownTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsNilBoardSizeBreakdown() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertNil(view.filteredBoardSizeBreakdownText)
        XCTAssertNil(view.filteredBoardSizeBreakdownAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSizeBreakdownCountsSizesAndOmitsZeros() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 5, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .daily, didWin: true),
            GameHistoryEntry(score: 2400, highestTile: 4096, boardSize: 4, mode: .endless, didWin: true)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredBoardSizeBreakdownText, "4×4 3 · 5×5 1")
        XCTAssertEqual(
            allView.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 4×4 3 games, 5×5 1 game"
        )

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredBoardSizeBreakdownText, "4×4 1 · 5×5 1")
        XCTAssertEqual(
            classicView.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 4×4 1 game, 5×5 1 game"
        )

        let dailyView = GameHistorySummaryView(entries: entries, selectedFilter: .daily)
        XCTAssertEqual(dailyView.filteredBoardSizeBreakdownText, "4×4 1")
        XCTAssertEqual(
            dailyView.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 4×4 1 game"
        )

        let fiveByFiveView = GameHistorySummaryView(entries: entries, selectedBoardSizeFilter: .fiveByFive)
        XCTAssertEqual(fiveByFiveView.filteredBoardSizeBreakdownText, "5×5 1")
        XCTAssertEqual(
            fiveByFiveView.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 5×5 1 game"
        )

        let emptyEndlessFive = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .endless,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertNil(emptyEndlessFive.filteredBoardSizeBreakdownText)
        XCTAssertNil(emptyEndlessFive.filteredBoardSizeBreakdownAccessibilityText)
    }
    #endif
}
