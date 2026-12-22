import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardSummaryTests: XCTestCase {
    func testInitialBoardSummaryMatchesCoordinator() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 14)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertEqual(viewModel.currentBoardSummary, coordinator.currentBoardSummary)
        XCTAssertEqual(viewModel.currentBoardSummary.size, 4)
        XCTAssertEqual(viewModel.currentBoardSummary.totalCells, 16)
    }

    func testBoardSummaryUpdatesOnMoveAndRestoresOnUndo() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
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
            generator: SeededGenerator(seed: 22)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let before = viewModel.currentBoardSummary

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.currentBoardSummary.score, 8)
        XCTAssertGreaterThanOrEqual(viewModel.currentBoardSummary.highestTile, 8)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.currentBoardSummary, before)
    }

    func testBoardSummaryTracksDailyChallengeAndStartNewGame() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 33)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)

        viewModel.startDailyChallenge(date: fixedDate, size: .fiveByFive)
        XCTAssertEqual(viewModel.currentBoardSummary.size, 5)
        XCTAssertEqual(viewModel.currentBoardSummary.totalCells, 25)
        XCTAssertEqual(viewModel.currentBoardSummary.status, .playing)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.currentBoardSummary.size, 5)
        XCTAssertEqual(viewModel.currentBoardSummary.score, 0)
        XCTAssertEqual(viewModel.currentBoardSummary, coordinator.currentBoardSummary)
    }
}
#endif
