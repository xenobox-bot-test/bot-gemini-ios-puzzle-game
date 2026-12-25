import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareSortOrderTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testShareFilteredSummaryTextIncludesNonDefaultSortOrderWhenMultipleEntries() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 800, highestTile: 512, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let newestView = GameHistorySummaryView(entries: entries, selectedSortOrder: .newest)
        XCTAssertTrue(newestView.shareFilteredSummaryText?.hasPrefix("Puzzle History — All\n") == true)

        let topScoreView = GameHistorySummaryView(entries: entries, selectedSortOrder: .highestScore)
        XCTAssertTrue(
            topScoreView.shareFilteredSummaryText?.hasPrefix("Puzzle History — All · Sorted by Top Score\n") == true
        )
        XCTAssertNotEqual(newestView.shareFilteredSummaryText, topScoreView.shareFilteredSummaryText)

        let singleEntryTopScore = GameHistorySummaryView(
            entries: [entries[0]],
            selectedSortOrder: .highestScore
        )
        XCTAssertTrue(singleEntryTopScore.shareFilteredSummaryText?.hasPrefix("Puzzle History — All\n") == true)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testChangingSortOrderClearsLastSharedHistorySummaryText() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 443)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let summary = "Puzzle History — All\nRecord: 1W 1L (50% Win Rate)"

        viewModel.recordSharedHistorySummary(summary)
        viewModel.selectHistorySortOrder(.newest)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)

        viewModel.selectHistorySortOrder(.highestScore)
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)

        viewModel.recordSharedHistorySummary(summary)
        viewModel.resetHistoryFilters()
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)
    }
    #endif
}
