import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class GameHistorySummaryVisualTests: XCTestCase {
    private func sampleEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(
                score: 4096,
                highestTile: 2048,
                boardSize: 4,
                mode: .classic,
                didWin: true,
                bestCombo: 4,
                finishedAt: Date(timeIntervalSince1970: 1_700_000_200)
            ),
            GameHistoryEntry(
                score: 1024,
                highestTile: 256,
                boardSize: 5,
                mode: .daily,
                didWin: false,
                bestCombo: 2,
                finishedAt: Date(timeIntervalSince1970: 1_700_000_100)
            )
        ]
    }

    func testHistoryCountBadgeTextReflectsFilteredCount() {
        let entries = sampleEntries()
        let allView = GameHistorySummaryView(entries: entries)
        XCTAssertEqual(allView.historyCountBadgeText, "2 shown")

        let dailyView = GameHistorySummaryView(entries: entries, selectedFilter: .daily)
        XCTAssertEqual(dailyView.historyCountBadgeText, "1 shown")

        let emptyView = GameHistorySummaryView(entries: entries, selectedFilter: .endless)
        XCTAssertEqual(emptyView.historyCountBadgeText, "0 shown")
    }

    func testActiveFilterAndSortSelectionHelpers() {
        let view = GameHistorySummaryView(
            entries: sampleEntries(),
            selectedFilter: .classic,
            selectedBoardSizeFilter: .fourByFour,
            selectedSortOrder: .highestScore,
            highestTileBreakdownSort: .frequencyDescending
        )

        XCTAssertTrue(view.isSelectedFilter(.classic))
        XCTAssertFalse(view.isSelectedFilter(.all))
        XCTAssertFalse(view.isSelectedFilter(.daily))

        XCTAssertTrue(view.isSelectedBoardSizeFilter(.fourByFour))
        XCTAssertFalse(view.isSelectedBoardSizeFilter(.fiveByFive))

        XCTAssertTrue(view.isSelectedSortOrder(.highestScore))
        XCTAssertFalse(view.isSelectedSortOrder(.newest))

        XCTAssertTrue(view.isSelectedHighestTileBreakdownSort(.frequencyDescending))
        XCTAssertFalse(view.isSelectedHighestTileBreakdownSort(.tileValueDescending))
    }

    func testEntryStatusIconAndAccentColorDistinguishWinAndLoss() {
        let entries = sampleEntries()
        let winEntry = entries[0]
        let lossEntry = entries[1]
        let view = GameHistorySummaryView(entries: entries)

        XCTAssertEqual(view.entryStatusSystemImage(for: winEntry), "trophy.fill")
        XCTAssertEqual(view.entryStatusAccentColor(for: winEntry), .orange)

        XCTAssertEqual(view.entryStatusSystemImage(for: lossEntry), "circle.fill")
        XCTAssertEqual(view.entryStatusAccentColor(for: lossEntry), .secondary)
    }
}
#endif
