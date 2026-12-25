import XCTest
@testable import PuzzleGameCore

final class GameHistoryShareStaleStateBugTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRecordSharedHistorySummaryIgnoresBlankStrings() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 440)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.recordSharedHistorySummary("")
        viewModel.recordSharedHistorySummary("   \n\t  ")
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)

        let summary = "Puzzle History — All\nRecord: 1W 0L (100% Win Rate)"
        viewModel.recordSharedHistorySummary(summary)
        viewModel.recordSharedHistorySummary("   ")
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testChangingFiltersClearsStaleSharedHistorySummary() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            generator: SeededGenerator(seed: 441)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let summary = "Puzzle History — All\nRecord: 2W 1L (67% Win Rate)"

        viewModel.recordSharedHistorySummary(summary)
        viewModel.selectHistoryFilter(.all)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)

        viewModel.selectHistoryFilter(.classic)
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)

        viewModel.recordSharedHistorySummary(summary)
        viewModel.selectHistoryBoardSizeFilter(.all)
        XCTAssertEqual(viewModel.lastSharedHistorySummaryText, summary)

        viewModel.selectHistoryBoardSizeFilter(.fiveByFive)
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)

        viewModel.recordSharedHistorySummary(summary)
        viewModel.resetHistoryFilters()
        XCTAssertNil(viewModel.lastSharedHistorySummaryText)
    }
    #endif
}
