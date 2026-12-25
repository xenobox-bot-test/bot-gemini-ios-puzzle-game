import XCTest
@testable import PuzzleGameCore

final class GameHistoryBreakdownCollapseOnFilterChangeTests: XCTestCase {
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
    func testChangingFilterSizeSortAndResettingCollapsesExpandedBreakdown() {
        var selectedFilters: [GameHistoryFilter] = []
        var selectedSizes: [GameHistoryBoardSizeFilter] = []
        var selectedSorts: [GameHistorySortOrder] = []
        var resetCount = 0
        var expandedEvents: [Bool] = []

        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            selectedFilter: .all,
            selectedBoardSizeFilter: .all,
            selectedSortOrder: .newest,
            onSelectFilter: { selectedFilters.append($0) },
            onSelectBoardSizeFilter: { selectedSizes.append($0) },
            onSelectSortOrder: { selectedSorts.append($0) },
            onResetFilters: { resetCount += 1 },
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) }
        )

        view.selectFilter(.all)
        view.selectBoardSizeFilter(.all)
        view.selectSortOrder(.newest)
        XCTAssertTrue(expandedEvents.isEmpty)

        view.selectFilter(.classic)
        view.selectBoardSizeFilter(.fiveByFive)
        view.selectSortOrder(.highestScore)
        view.resetFilters()

        XCTAssertEqual(selectedFilters, [.all, .classic])
        XCTAssertEqual(selectedSizes, [.all, .fiveByFive])
        XCTAssertEqual(selectedSorts, [.newest, .highestScore])
        XCTAssertEqual(resetCount, 1)
        XCTAssertEqual(expandedEvents, [false, false, false, false])
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFilterAndResetDoNotEmitCollapseWhenAlreadyCollapsed() {
        var expandedEvents: [Bool] = []
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            onSelectFilter: { _ in },
            onSelectBoardSizeFilter: { _ in },
            onSelectSortOrder: { _ in },
            onResetFilters: {},
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: false,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) }
        )

        view.selectFilter(.daily)
        view.selectBoardSizeFilter(.fourByFour)
        view.selectSortOrder(.highestScore)
        view.resetFilters()

        XCTAssertTrue(expandedEvents.isEmpty)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMissingActionHandlersDoNotCollapseExpandedBreakdown() {
        var expandedEvents: [Bool] = []
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) }
        )

        view.selectFilter(.classic)
        view.selectBoardSizeFilter(.fiveByFive)
        view.selectSortOrder(.highestScore)
        view.resetFilters()

        XCTAssertTrue(expandedEvents.isEmpty)
    }
    #endif
}
