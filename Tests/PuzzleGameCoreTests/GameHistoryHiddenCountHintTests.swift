import XCTest
@testable import PuzzleGameCore

final class GameHistoryHiddenCountHintTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHiddenEntryCountTextDistinguishesNoHistoryFromFilteredOutHistory() {
        let e1 = GameHistoryEntry(score: 1200, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        let e2 = GameHistoryEntry(score: 3600, highestTile: 2048, boardSize: 5, mode: .daily, didWin: true)

        let noHistory = GameHistorySummaryView(entries: [], selectedFilter: .endless)
        XCTAssertNil(noHistory.hiddenEntryCountText)

        let matching = GameHistorySummaryView(entries: [e1, e2], selectedFilter: .daily)
        XCTAssertNil(matching.hiddenEntryCountText)

        let oneHidden = GameHistorySummaryView(entries: [e1], selectedFilter: .daily)
        XCTAssertEqual(oneHidden.hiddenEntryCountText, "1 game hidden by filters")

        let multipleHidden = GameHistorySummaryView(
            entries: [e1, e2],
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fiveByFive
        )
        XCTAssertEqual(multipleHidden.hiddenEntryCountText, "2 games hidden by filters")
    }
    #endif
}
