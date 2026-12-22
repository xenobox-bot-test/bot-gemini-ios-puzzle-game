import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardSummaryEdgeCasesTests: XCTestCase {
    func testCurrentBoardSummaryIgnoresShortDragAndUpdatesOnValidDragAndUndo() {
        let board = GameBoard(
            cells: [
                [0, 2, 0, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 18)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let before = viewModel.currentBoardSummary

        viewModel.handleDrag(dx: 2, dy: 0)
        XCTAssertEqual(viewModel.currentBoardSummary, before)

        viewModel.handleDrag(dx: -120, dy: 0)
        XCTAssertEqual(viewModel.currentBoardSummary.score, 4)
        XCTAssertEqual(viewModel.currentBoardSummary, coordinator.currentBoardSummary)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.currentBoardSummary, before)
    }

    func testCurrentBoardSummaryRestoresOnRetryCurrentDailyChallenge() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 44)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)

        viewModel.startDailyChallenge(date: fixedDate, size: .fourByFour)
        let initialDailySummary = viewModel.currentBoardSummary
        XCTAssertEqual(initialDailySummary.score, 0)
        XCTAssertEqual(initialDailySummary.status, .playing)

        viewModel.send(.move(.left))
        viewModel.send(.move(.up))
        viewModel.retryCurrentDailyChallenge(fallbackDate: fixedDate)

        XCTAssertEqual(viewModel.currentBoardSummary, initialDailySummary)
        XCTAssertEqual(viewModel.currentBoardSummary, coordinator.currentBoardSummary)
    }

    func testCurrentBoardSummaryTracksBoardSizeSelectionRoundTrip() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 61)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.currentBoardSummary.size, 5)
        XCTAssertEqual(viewModel.currentBoardSummary.totalCells, 25)
        XCTAssertEqual(viewModel.currentBoardSummary, viewModel.rootState.boardSummary)

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(viewModel.currentBoardSummary.size, 4)
        XCTAssertEqual(viewModel.currentBoardSummary.totalCells, 16)
        XCTAssertEqual(viewModel.currentBoardSummary, coordinator.currentBoardSummary)
    }
}
#endif
