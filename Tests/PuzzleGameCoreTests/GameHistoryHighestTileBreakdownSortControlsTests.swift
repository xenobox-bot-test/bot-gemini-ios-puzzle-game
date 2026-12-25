import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownSortControlsTests: XCTestCase {
    #if canImport(SwiftUI)
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 500, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 5, mode: .daily, didWin: false),
            GameHistoryEntry(score: 2400, highestTile: 2048, boardSize: 5, mode: .endless, didWin: true)
        ]
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSortControlsVisibilityAndAccessibilityLabels() {
        let multiBucket = GameHistorySummaryView(
            entries: sampleEntries(),
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { _ in }
        )
        XCTAssertTrue(multiBucket.shouldShowHighestTileBreakdownSortControls)
        XCTAssertEqual(
            multiBucket.highestTileBreakdownSortButtonAccessibilityLabel(for: .tileValueDescending),
            "Sort highest tiles by highest tile value"
        )
        XCTAssertEqual(
            multiBucket.highestTileBreakdownSortButtonAccessibilityLabel(for: .frequencyDescending),
            "Sort highest tiles by frequency, selected"
        )

        let singleBucket = GameHistorySummaryView(
            entries: [
                GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
                GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
            ],
            onSelectHighestTileBreakdownSort: { _ in }
        )
        XCTAssertFalse(singleBucket.shouldShowHighestTileBreakdownSortControls)

        let noHandler = GameHistorySummaryView(entries: sampleEntries())
        XCTAssertFalse(noHandler.shouldShowHighestTileBreakdownSortControls)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSelectSortCallbackAndCollapseBehavior() {
        var selected: [GameHistoryHighestTileBreakdownSort] = []
        var expandedEvents: [Bool] = []

        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 2,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) },
            highestTileBreakdownSort: .tileValueDescending,
            onSelectHighestTileBreakdownSort: { selected.append($0) }
        )

        view.selectHighestTileBreakdownSort(.tileValueDescending)
        XCTAssertTrue(expandedEvents.isEmpty)

        view.selectHighestTileBreakdownSort(.frequencyDescending)
        XCTAssertEqual(selected, [.tileValueDescending, .frequencyDescending])
        XCTAssertEqual(expandedEvents, [false])
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSelectSortNoOpWithoutHandler() {
        var expandedEvents: [Bool] = []
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) }
        )
        view.selectHighestTileBreakdownSort(.frequencyDescending)
        XCTAssertTrue(expandedEvents.isEmpty)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSortControlsHiddenWhenAllBucketsHaveEqualCounts() {
        let allOnce = [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1800, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true)
        ]
        let viewAllOnce = GameHistorySummaryView(
            entries: allOnce,
            highestTileBreakdownSort: .tileValueDescending,
            onSelectHighestTileBreakdownSort: { _ in }
        )
        XCTAssertFalse(viewAllOnce.shouldShowHighestTileBreakdownSortControls)

        let viewAllTwice = GameHistorySummaryView(
            entries: allOnce + allOnce,
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { _ in }
        )
        XCTAssertFalse(viewAllTwice.shouldShowHighestTileBreakdownSortControls)

        let distinctCounts = allOnce + [
            GameHistoryEntry(score: 450, highestTile: 512, boardSize: 4, mode: .classic, didWin: false)
        ]
        let viewDistinct = GameHistorySummaryView(
            entries: distinctCounts,
            highestTileBreakdownSort: .tileValueDescending,
            onSelectHighestTileBreakdownSort: { _ in }
        )
        XCTAssertTrue(viewDistinct.shouldShowHighestTileBreakdownSortControls)
    }
    #endif
}
