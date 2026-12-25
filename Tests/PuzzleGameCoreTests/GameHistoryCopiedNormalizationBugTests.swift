import XCTest
@testable import PuzzleGameCore

final class GameHistoryCopiedNormalizationBugTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCopiedStateMatchesAfterTrimAndCRLFNormalization() {
        let entries = [
            GameHistoryEntry(score: 1200, highestTile: 2048, boardSize: 4, mode: .classic, didWin: true, bestCombo: 4)
        ]
        let baseView = GameHistorySummaryView(entries: entries)
        let summary = baseView.shareFilteredSummaryText ?? ""
        let crlfPadded = "  " + summary.replacingOccurrences(of: "\n", with: "\r\n") + "\n  "

        let view = GameHistorySummaryView(entries: entries, lastSharedSummaryText: crlfPadded)
        XCTAssertTrue(view.isCurrentSummaryCopied)
        XCTAssertEqual(view.shareButtonTitle, "Copied")

        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 444)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        viewModel.recordSharedHistorySummary(crlfPadded)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)
    }
    #endif
}
