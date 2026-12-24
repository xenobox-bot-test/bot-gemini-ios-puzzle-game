import XCTest
@testable import PuzzleGameCore

final class GameHistorySortControlsBugTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSortControlsHiddenWhenEmptyOrSingleEntry() {
        let singleEntry = GameHistoryEntry(
            score: 1200,
            highestTile: 512,
            boardSize: 4,
            mode: .classic,
            didWin: false,
            bestCombo: 2
        )
        let secondEntry = GameHistoryEntry(
            score: 2400,
            highestTile: 1024,
            boardSize: 4,
            mode: .classic,
            didWin: false,
            bestCombo: 4
        )

        let emptyView = GameHistorySummaryView(
            entries: [],
            onSelectSortOrder: { _ in }
        )
        XCTAssertFalse(emptyView.shouldShowSortControls)

        let singleView = GameHistorySummaryView(
            entries: [singleEntry],
            onSelectSortOrder: { _ in }
        )
        XCTAssertFalse(singleView.shouldShowSortControls)

        let multiView = GameHistorySummaryView(
            entries: [singleEntry, secondEntry],
            onSelectSortOrder: { _ in }
        )
        XCTAssertTrue(multiView.shouldShowSortControls)

        let noCallbackView = GameHistorySummaryView(
            entries: [singleEntry, secondEntry],
            onSelectSortOrder: nil
        )
        XCTAssertFalse(noCallbackView.shouldShowSortControls)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilitySummaryIncludesNonDefaultSortOrderOnlyWhenSortable() {
        let e1 = GameHistoryEntry(score: 1200, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        let e2 = GameHistoryEntry(score: 2400, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)

        let emptyTopScore = GameHistorySummaryView(entries: [], selectedSortOrder: .highestScore)
        XCTAssertEqual(emptyTopScore.accessibilitySummary, "Recent Games, All, No games played yet")

        let singleTopScore = GameHistorySummaryView(entries: [e1], selectedSortOrder: .highestScore)
        XCTAssertEqual(singleTopScore.accessibilitySummary, "Recent Games, All, 1 game")

        let multiNewest = GameHistorySummaryView(entries: [e1, e2], selectedSortOrder: .newest)
        XCTAssertEqual(multiNewest.accessibilitySummary, "Recent Games, All, 2 games")

        let multiTopScore = GameHistorySummaryView(entries: [e1, e2], selectedSortOrder: .highestScore)
        XCTAssertEqual(multiTopScore.accessibilitySummary, "Recent Games, All, 2 games, sorted by Top Score")
    }
    #endif
}
