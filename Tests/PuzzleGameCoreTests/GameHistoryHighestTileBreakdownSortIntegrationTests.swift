import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownSortIntegrationTests: XCTestCase {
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
    func testAccessibilitySummaryIncludesBreakdownSortOnlyWhenMultiBucketFrequency() {
        let frequencyMulti = GameHistorySummaryView(
            entries: sampleEntries(),
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertTrue(frequencyMulti.accessibilitySummary.contains("tiles sorted by frequency"))

        let valueMulti = GameHistorySummaryView(
            entries: sampleEntries(),
            highestTileBreakdownSort: .tileValueDescending
        )
        XCTAssertFalse(valueMulti.accessibilitySummary.contains("tiles sorted by"))

        let frequencySingle = GameHistorySummaryView(
            entries: [
                GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
                GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
            ],
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertFalse(frequencySingle.accessibilitySummary.contains("tiles sorted by"))

        let emptyView = GameHistorySummaryView(
            entries: [],
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertFalse(emptyView.accessibilitySummary.contains("tiles sorted by"))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetFiltersResetsBreakdownSortAndCountsAsActiveFilter() {
        var resetCount = 0
        var sortUpdates: [GameHistoryHighestTileBreakdownSort] = []
        var expandedEvents: [Bool] = []

        let frequencyView = GameHistorySummaryView(
            entries: sampleEntries(),
            onResetFilters: { resetCount += 1 },
            maxDisplayedHighestTileBuckets: 2,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { expandedEvents.append($0) },
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { sortUpdates.append($0) }
        )

        XCTAssertTrue(frequencyView.hasActiveFilters)
        XCTAssertTrue(frequencyView.shouldShowResetFiltersButton)

        frequencyView.resetFilters()
        XCTAssertEqual(resetCount, 1)
        XCTAssertEqual(sortUpdates, [.tileValueDescending])
        XCTAssertEqual(expandedEvents, [false])

        sortUpdates.removeAll()
        resetCount = 0

        let defaultView = GameHistorySummaryView(
            entries: sampleEntries(),
            onResetFilters: { resetCount += 1 },
            highestTileBreakdownSort: .tileValueDescending,
            onSelectHighestTileBreakdownSort: { sortUpdates.append($0) }
        )

        XCTAssertFalse(defaultView.hasActiveFilters)
        XCTAssertFalse(defaultView.shouldShowResetFiltersButton)

        defaultView.resetFilters()
        XCTAssertEqual(resetCount, 1)
        XCTAssertTrue(sortUpdates.isEmpty)

        var noResetSortUpdates: [GameHistoryHighestTileBreakdownSort] = []
        let noResetHandler = GameHistorySummaryView(
            entries: sampleEntries(),
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { noResetSortUpdates.append($0) }
        )
        noResetHandler.resetFilters()
        XCTAssertTrue(noResetSortUpdates.isEmpty)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testReadOnlyBreakdownSortDoesNotTriggerActiveFilterOrResetButton() {
        var resetCount = 0
        let readOnlyView = GameHistorySummaryView(
            entries: sampleEntries(),
            onResetFilters: { resetCount += 1 },
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: nil
        )

        XCTAssertFalse(readOnlyView.hasActiveFilters)
        XCTAssertFalse(readOnlyView.shouldShowResetFiltersButton)

        readOnlyView.resetFilters()
        XCTAssertEqual(resetCount, 1)

        let editableView = GameHistorySummaryView(
            entries: sampleEntries(),
            onResetFilters: { resetCount += 1 },
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { _ in }
        )

        XCTAssertTrue(editableView.hasActiveFilters)
        XCTAssertTrue(editableView.shouldShowResetFiltersButton)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testTiedBucketCountsHideResetButtonWhenNoOtherFilterActiveButStillResetWithFilter() {
        let tiedEntries = [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 900, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
        var resetCount = 0
        var sortUpdates: [GameHistoryHighestTileBreakdownSort] = []

        let tiedNoFilter = GameHistorySummaryView(
            entries: tiedEntries,
            onResetFilters: { resetCount += 1 },
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { sortUpdates.append($0) }
        )
        XCTAssertFalse(tiedNoFilter.shouldShowHighestTileBreakdownSortControls)
        XCTAssertFalse(tiedNoFilter.hasActiveFilters)
        XCTAssertFalse(tiedNoFilter.shouldShowResetFiltersButton)

        let tiedWithFilter = GameHistorySummaryView(
            entries: tiedEntries,
            selectedFilter: .classic,
            onResetFilters: { resetCount += 1 },
            highestTileBreakdownSort: .frequencyDescending,
            onSelectHighestTileBreakdownSort: { sortUpdates.append($0) }
        )
        XCTAssertTrue(tiedWithFilter.hasActiveFilters)
        XCTAssertTrue(tiedWithFilter.shouldShowResetFiltersButton)

        tiedWithFilter.resetFilters()
        XCTAssertEqual(resetCount, 1)
        XCTAssertEqual(sortUpdates, [.tileValueDescending])
    }
    #endif
}
