import XCTest
@testable import PuzzleGameCore

final class GameHistoryAverageComboAndNormalizationTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testEmptyHistoryReturnsZeroAndNilAverageCombo() {
        let view = GameHistorySummaryView(entries: [])
        XCTAssertEqual(view.filteredAverageCombo, 0)
        XCTAssertNil(view.filteredAverageComboText)
        XCTAssertNil(view.filteredAverageComboAccessibilityText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAverageComboRoundsAndUpdatesWithFilters() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 1),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2),
            GameHistoryEntry(score: 1600, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true, bestCombo: 4)
        ]

        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.filteredAverageCombo, 2)
        XCTAssertEqual(allView.filteredAverageComboText, "Avg Combo 2")
        XCTAssertEqual(allView.filteredAverageComboAccessibilityText, "Filtered average combo, 2")

        let classicView = GameHistorySummaryView(entries: entries, selectedFilter: .classic)
        XCTAssertEqual(classicView.filteredAverageCombo, 2)
        XCTAssertEqual(classicView.filteredAverageComboText, "Avg Combo 2")

        let fiveByFiveView = GameHistorySummaryView(entries: entries, selectedBoardSizeFilter: .fiveByFive)
        XCTAssertEqual(fiveByFiveView.filteredAverageCombo, 4)
        XCTAssertEqual(fiveByFiveView.filteredAverageComboAccessibilityText, "Filtered average combo, 4")

        let emptyEndless = GameHistorySummaryView(entries: entries, selectedFilter: .endless)
        XCTAssertEqual(emptyEndless.filteredAverageCombo, 0)
        XCTAssertNil(emptyEndless.filteredAverageComboText)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAverageComboClampsNegativeAndAvoidsOverflow() {
        let negativeEntries = [
            GameHistoryEntry(score: 100, highestTile: 64, boardSize: 4, mode: .classic, didWin: false, bestCombo: -5),
            GameHistoryEntry(score: 200, highestTile: 128, boardSize: 4, mode: .classic, didWin: false, bestCombo: 4)
        ]
        let negativeView = GameHistorySummaryView(entries: negativeEntries)
        XCTAssertEqual(negativeView.filteredAverageCombo, 2)

        let hugeEntries = [
            GameHistoryEntry(score: 100, highestTile: 64, boardSize: 4, mode: .classic, didWin: true, bestCombo: Int.max),
            GameHistoryEntry(score: 200, highestTile: 128, boardSize: 4, mode: .classic, didWin: true, bestCombo: Int.max)
        ]
        let hugeView = GameHistorySummaryView(entries: hugeEntries)
        XCTAssertEqual(hugeView.filteredAverageCombo, Int.max)
    }
    #endif

    func testNormalizationHelperStandardizesLineEndingsAndTrimsWhitespace() {
        let raw = "  Line 1\r\nLine 2\rLine 3\n  "
        XCTAssertEqual(GameHistoryTextNormalization.normalizedSummaryText(raw), "Line 1\nLine 2\nLine 3")
        XCTAssertEqual(GameHistoryTextNormalization.normalizedSummaryText(" \r\n\r "), "")
    }
}
