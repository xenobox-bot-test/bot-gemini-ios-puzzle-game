import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedBreakdownSortTests: XCTestCase {
    #if canImport(SwiftUI)
    private func multiBucketEntries() -> [GameHistoryEntry] {
        [
            GameHistoryEntry(score: 400, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 500, highestTile: 512, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCopiedStateAndShareA11yInvalidateWhenBreakdownSortChangesOnMultiBucket() {
        let entries = multiBucketEntries()
        let valueSorted = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .tileValueDescending
        )
        guard let copiedText = valueSorted.shareFilteredSummaryText else {
            return XCTFail("Expected shareFilteredSummaryText to be non-nil")
        }

        let crlfNormalizedCopied = "  " + copiedText.replacingOccurrences(of: "\n", with: "\r\n") + "\n"
        let sameSortCopied = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            lastSharedSummaryText: crlfNormalizedCopied,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .tileValueDescending
        )
        XCTAssertTrue(sameSortCopied.isCurrentSummaryCopied)
        XCTAssertEqual(sameSortCopied.shareButtonTitle, "Copied")
        XCTAssertEqual(
            sameSortCopied.shareButtonAccessibilityLabel,
            "Filtered history summary copied, Classic"
        )

        let changedSort = GameHistorySummaryView(
            entries: entries,
            selectedFilter: .classic,
            lastSharedSummaryText: crlfNormalizedCopied,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertNotEqual(changedSort.shareFilteredSummaryText, copiedText)
        XCTAssertFalse(changedSort.isCurrentSummaryCopied)
        XCTAssertEqual(changedSort.shareButtonTitle, "Share Summary")
        XCTAssertEqual(
            changedSort.shareButtonAccessibilityLabel,
            "Share filtered history summary, Classic, tiles sorted by frequency"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCopiedStateRemainsValidWhenBreakdownSortChangesOnSingleBucket() {
        let singleBucket = [
            GameHistoryEntry(score: 1200, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false),
            GameHistoryEntry(score: 1500, highestTile: 1024, boardSize: 4, mode: .classic, didWin: false)
        ]
        let valueSorted = GameHistorySummaryView(
            entries: singleBucket,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .tileValueDescending
        )
        let copiedText = valueSorted.shareFilteredSummaryText

        let frequencySorted = GameHistorySummaryView(
            entries: singleBucket,
            lastSharedSummaryText: copiedText,
            onShareSummary: { _ in },
            highestTileBreakdownSort: .frequencyDescending
        )
        XCTAssertEqual(frequencySorted.shareFilteredSummaryText, copiedText)
        XCTAssertTrue(frequencySorted.isCurrentSummaryCopied)
        XCTAssertEqual(frequencySorted.shareButtonTitle, "Copied")
        XCTAssertEqual(
            frequencySorted.shareButtonAccessibilityLabel,
            "Filtered history summary copied"
        )
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testShareSummaryKeepsFullFrequencySortedBreakdownWhenInlineIsTruncated() {
        let view = GameHistorySummaryView(
            entries: multiBucketEntries(),
            onShareSummary: { _ in },
            maxDisplayedHighestTileBuckets: 1,
            isHighestTileBreakdownExpanded: false,
            highestTileBreakdownSort: .frequencyDescending
        )

        XCTAssertEqual(view.filteredHighestTileBreakdownText, "512 ×2 · +1 more")
        XCTAssertTrue(view.shareFilteredSummaryText?.contains("Tiles (by count): 512 ×2 · 1024 ×1") == true)
        XCTAssertEqual(
            view.shareButtonAccessibilityLabel,
            "Share filtered history summary, tiles sorted by frequency"
        )
    }
    #endif
}
