import XCTest
@testable import PuzzleGameCore

final class GameHistoryBoardSizeBreakdownBugTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSizeBreakdownIncludesNonDefaultSizesSortedAscending() {
        let entries = [
            GameHistoryEntry(score: 900, highestTile: 512, boardSize: 6, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 300, highestTile: 256, boardSize: 3, mode: .daily, didWin: false),
            GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 6, mode: .endless, didWin: true),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 5, mode: .classic, didWin: false)
        ]

        let view = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(view.filteredBoardSizeBreakdownText, "3×3 1 · 4×4 1 · 5×5 1 · 6×6 2")
        XCTAssertEqual(
            view.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 3×3 1 game, 4×4 1 game, 5×5 1 game, 6×6 2 games"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSizeBreakdownDoesNotReturnNilWhenOnlyCustomSizesExist() {
        let entries = [
            GameHistoryEntry(score: 500, highestTile: 256, boardSize: 6, mode: .classic, didWin: false)
        ]

        let view = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(view.filteredBoardSizeBreakdownText, "6×6 1")
        XCTAssertEqual(
            view.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 6×6 1 game"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSizeBreakdownClampsInvalidBoardSizeToMinimumTwo() {
        let entries = [
            GameHistoryEntry(score: 100, highestTile: 64, boardSize: 1, mode: .classic, didWin: false)
        ]

        let view = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(view.filteredBoardSizeBreakdownText, "2×2 1")
        XCTAssertEqual(
            view.filteredBoardSizeBreakdownAccessibilityText,
            "Filtered board sizes, 2×2 1 game"
        )
    }
    #endif
}
