import XCTest
@testable import PuzzleGameCore

final class GameHistoryHighestTileBreakdownToggleTests: XCTestCase {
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
    func testCollapsedAndExpandedStatesAndToggleCallback() {
        var toggledValues: [Bool] = []
        let collapsedView = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: false,
            onToggleHighestTileBreakdownExpanded: { toggledValues.append($0) }
        )

        XCTAssertTrue(collapsedView.canToggleHighestTileBreakdownExpansion)
        XCTAssertTrue(collapsedView.shouldShowHighestTileBreakdownToggleButton)
        XCTAssertEqual(collapsedView.filteredHighestTileBreakdownText, "2048 ×1 · 1024 ×1 · 512 ×1 · +2 more")
        XCTAssertEqual(collapsedView.highestTileBreakdownToggleTitle, "Show all 5 tiles")
        XCTAssertEqual(
            collapsedView.highestTileBreakdownToggleAccessibilityLabel,
            "Expand highest tile breakdown to show all 5 tiles"
        )
        collapsedView.toggleHighestTileBreakdownExpanded()
        XCTAssertEqual(toggledValues, [true])

        let expandedView = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { toggledValues.append($0) }
        )

        XCTAssertTrue(expandedView.canToggleHighestTileBreakdownExpansion)
        XCTAssertTrue(expandedView.shouldShowHighestTileBreakdownToggleButton)
        XCTAssertEqual(expandedView.filteredHighestTileBreakdownText, "2048 ×1 · 1024 ×1 · 512 ×1 · 256 ×1 · 128 ×1")
        XCTAssertEqual(
            expandedView.filteredHighestTileBreakdownAccessibilityText,
            "Filtered highest tiles, 2048 1 game, 1024 1 game, 512 1 game, 256 1 game, 128 1 game"
        )
        XCTAssertEqual(expandedView.highestTileBreakdownToggleTitle, "Show top 3")
        XCTAssertEqual(
            expandedView.highestTileBreakdownToggleAccessibilityLabel,
            "Collapse highest tile breakdown to top 3 tiles"
        )
        expandedView.toggleHighestTileBreakdownExpanded()
        XCTAssertEqual(toggledValues, [true, false])
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testToggleHiddenAndNoOpWhenNotTruncatableOrMissingCallback() {
        var called = false
        let filteredView = GameHistorySummaryView(
            entries: sampleEntries(),
            selectedFilter: .classic,
            maxDisplayedHighestTileBuckets: 3,
            onToggleHighestTileBreakdownExpanded: { _ in called = true }
        )
        XCTAssertFalse(filteredView.canToggleHighestTileBreakdownExpansion)
        XCTAssertFalse(filteredView.shouldShowHighestTileBreakdownToggleButton)
        XCTAssertNil(filteredView.highestTileBreakdownToggleTitle)
        XCTAssertNil(filteredView.highestTileBreakdownToggleAccessibilityLabel)
        filteredView.toggleHighestTileBreakdownExpanded()
        XCTAssertFalse(called)

        let noCallbackView = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 3
        )
        XCTAssertTrue(noCallbackView.canToggleHighestTileBreakdownExpansion)
        XCTAssertFalse(noCallbackView.shouldShowHighestTileBreakdownToggleButton)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSingularCollapseAccessibilityLabelForLimitOne() {
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            maxDisplayedHighestTileBuckets: 1,
            isHighestTileBreakdownExpanded: true,
            onToggleHighestTileBreakdownExpanded: { _ in }
        )
        XCTAssertEqual(view.highestTileBreakdownToggleTitle, "Show top 1")
        XCTAssertEqual(
            view.highestTileBreakdownToggleAccessibilityLabel,
            "Collapse highest tile breakdown to top 1 tile"
        )
    }
    #endif
}
