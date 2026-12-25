import XCTest
@testable import PuzzleGameCore

final class GameHistoryBreakdownVisibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testModeAndBoardSizeBreakdownVisibilityForEmptySingleAndMultipleBuckets() {
        let emptyView = GameHistorySummaryView(entries: [])
        XCTAssertFalse(emptyView.shouldShowModeBreakdown)
        XCTAssertFalse(emptyView.shouldShowBoardSizeBreakdown)

        let singleBucketEntries = [
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
        let singleBucketView = GameHistorySummaryView(entries: singleBucketEntries)
        XCTAssertFalse(singleBucketView.shouldShowModeBreakdown)
        XCTAssertFalse(singleBucketView.shouldShowBoardSizeBreakdown)
        XCTAssertEqual(singleBucketView.filteredModeBreakdownText, "Classic 2")
        XCTAssertEqual(singleBucketView.filteredBoardSizeBreakdownText, "4×4 2")

        let mixedEntries = [
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1400, highestTile: 1024, boardSize: 5, mode: .daily, didWin: true)
        ]
        let mixedView = GameHistorySummaryView(entries: mixedEntries)
        XCTAssertTrue(mixedView.shouldShowModeBreakdown)
        XCTAssertTrue(mixedView.shouldShowBoardSizeBreakdown)

        let filteredToClassic = GameHistorySummaryView(entries: mixedEntries, selectedFilter: .classic)
        XCTAssertFalse(filteredToClassic.shouldShowModeBreakdown)
        XCTAssertFalse(filteredToClassic.shouldShowBoardSizeBreakdown)
        XCTAssertEqual(filteredToClassic.filteredModeBreakdownAccessibilityText, "Filtered modes, Classic 1 game")
        XCTAssertEqual(filteredToClassic.filteredBoardSizeBreakdownAccessibilityText, "Filtered board sizes, 4×4 1 game")
    }
    #endif
}
