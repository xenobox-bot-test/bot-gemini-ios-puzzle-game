import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownSortTests: XCTestCase {
    #if canImport(SwiftUI)
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 500, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 600, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 1300, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 2400, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFrequencySortOrdersByCountDescendingThenTileValueDescending() {
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            highestTileBreakdownSort: .frequencyDescending
        )

        XCTAssertEqual(view.filteredHighestTileBreakdownText, "512 ×3 · 1024 ×2 · 2048 ×1")
        XCTAssertEqual(
            view.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles by frequency, 512 3 games, 1024 2 games, 2048 1 game"
        )
        XCTAssertTrue(
            view.shareFilteredSummaryText?.contains("Tiles (by count): 512 ×3 · 1024 ×2 · 2048 ×1") == true
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFrequencySortBreaksTiesByHigherTileAndRespectsTruncationLimit() {
        let entries = [
            GameHistoryEntry(score: 200, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 300, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1000, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 2200, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]

        let view = GameHistorySummaryView(
            entries: entries,
            maxDisplayedHighestTileBuckets: 2,
            highestTileBreakdownSort: .frequencyDescending
        )

        XCTAssertEqual(view.filteredHighestTileBreakdownText, "1024 ×2 · 256 ×2 · +1 more")
        XCTAssertEqual(
            view.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles by frequency, 1024 2 games, 256 2 games, and 1 more tile"
        )
        XCTAssertTrue(
            view.shareFilteredSummaryText?.contains("Tiles (by count): 1024 ×2 · 256 ×2 · 2048 ×1") == true
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSortEnumDisplayAndAccessibilityNames() {
        XCTAssertEqual(GameHistoryHighestTileBreakdownSort.tileValueDescending.displayName, "Tile")
        XCTAssertEqual(GameHistoryHighestTileBreakdownSort.frequencyDescending.displayName, "Count")
        XCTAssertEqual(GameHistoryHighestTileBreakdownSort.tileValueDescending.accessibilityName, "highest tile value")
        XCTAssertEqual(GameHistoryHighestTileBreakdownSort.frequencyDescending.accessibilityName, "frequency")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFrequencySortLabelOmittedForSingleTileBucket() {
        let entries = [
            GameHistoryEntry(score: 2000, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true),
            GameHistoryEntry(score: 2400, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true)
        ]

        let view = GameHistorySummaryView(
            entries: entries,
            highestTileBreakdownSort: .frequencyDescending
        )

        XCTAssertEqual(view.filteredHighestTileBreakdownText, "2048 ×2")
        XCTAssertEqual(view.filteredHighestTileBreakdownAccessibilityText, "Filtered highest tiles, 2048 2 games")
        XCTAssertTrue(view.shareFilteredSummaryText?.contains("Tiles: 2048 ×2") == true)
        XCTAssertFalse(view.shareFilteredSummaryText?.contains("Tiles (by count):") == true)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFrequencySortLabelsOmittedWhenAllBucketsHaveSameCount() {
        let allOnce = [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true)
        ]
        let viewAllOnce = GameHistorySummaryView(
            entries: allOnce,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertEqual(viewAllOnce.filteredHighestTileBreakdownText, "2048 ×1 · 1024 ×1 · 512 ×1")
        XCTAssertEqual(
            viewAllOnce.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 1 game, 1024 1 game, 512 1 game"
        )
        XCTAssertTrue(viewAllOnce.shareFilteredSummaryText?.contains("Tiles: 2048 ×1 · 1024 ×1 · 512 ×1") == true)
        XCTAssertFalse(viewAllOnce.shareFilteredSummaryText?.contains("Tiles (by count):") == true)
        XCTAssertFalse(viewAllOnce.accessibilitySummary.contains("tiles sorted by frequency"))
        XCTAssertFalse(viewAllOnce.shareButtonAccessibilityLabel.contains("tiles sorted by frequency"))

        let allTwice = allOnce + allOnce
        let viewAllTwice = GameHistorySummaryView(
            entries: allTwice,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertTrue(viewAllTwice.shareFilteredSummaryText?.contains("Tiles: 2048 ×2 · 1024 ×2 · 512 ×2") == true)
        XCTAssertFalse(viewAllTwice.shareFilteredSummaryText?.contains("Tiles (by count):") == true)
        XCTAssertFalse(viewAllTwice.accessibilitySummary.contains("tiles sorted by frequency"))
        XCTAssertFalse(viewAllTwice.shareButtonAccessibilityLabel.contains("tiles sorted by frequency"))
    }
    #endif
}
