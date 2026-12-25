import XCTest
@testable import PuzzleGameCore

final class GameHistoryAccessibilitySummaryBreakdownStateTests: XCTestCase {
    #if canImport(SwiftUI)
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 400, highestTile: 128, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 600, highestTile: 256, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1400, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 2200, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilitySummaryIncludesBreakdownExpandedAndCollapsedState() {
        let collapsed = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: false
        )
        XCTAssertEqual(
            collapsed.accessibilitySummary,
            "Recent Games, All, 5 games, tile breakdown collapsed"
        )

        let expanded = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: true
        )
        XCTAssertEqual(
            expanded.accessibilitySummary,
            "Recent Games, All, 5 games, tile breakdown expanded"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAccessibilitySummaryOmitsBreakdownStateWhenNotTruncatable() {
        let unlimited = GameHistorySummaryView(
            entries: sampleEntries(),
            isHighestTileBreakdownExpanded: true
        )
        XCTAssertEqual(unlimited.accessibilitySummary, "Recent Games, All, 5 games")

        let filtered = GameHistorySummaryView(
            entries: sampleEntries(),
            selectedFilter: .classic,
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: false
        )
        XCTAssertEqual(filtered.accessibilitySummary, "Recent Games, Classic, 3 games")
    }
    #endif
}
