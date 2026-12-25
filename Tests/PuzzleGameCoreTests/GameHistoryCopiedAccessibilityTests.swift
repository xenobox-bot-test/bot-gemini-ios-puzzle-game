import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedAccessibilityTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilitySummaryIncludesCopiedStateWhenMatched() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false, bestCombo: 2)
        ]

        let defaultView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(defaultView.accessibilitySummary, "Recent Games, All, 2 games")

        let copiedView = GameHistorySummaryView(
            entries: entries,
            lastSharedSummaryText: defaultView.shareFilteredSummaryText
        )
        XCTAssertEqual(copiedView.accessibilitySummary, "Recent Games, All, 2 games, summary copied")

        let sortedView = GameHistorySummaryView(
            entries: entries,
            selectedSortOrder: .highestScore
        )
        let copiedSortedView = GameHistorySummaryView(
            entries: entries,
            selectedSortOrder: .highestScore,
            lastSharedSummaryText: sortedView.shareFilteredSummaryText
        )
        XCTAssertEqual(
            copiedSortedView.accessibilitySummary,
            "Recent Games, All, 2 games, sorted by Top Score, summary copied"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testNewGameHistoryEntryClearsLastSharedHistorySummaryText() throws {
        let store = InMemoryGameStateStore()
        let statisticsStore = InMemoryGameStatisticsStore()
        let nearlyWonBoard = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try store.save(GameSession(board: nearlyWonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 442),
            statisticsStore: statisticsStore
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let summary = "Puzzle History — All\nRecord: 1W 0L (100% Win Rate)"

        viewModel.recordSharedHistorySummary(summary)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)
        XCTAssertTrue(viewModel.recentGames.isEmpty)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.recentGames.count, 1)
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)
    }
    #endif
}
