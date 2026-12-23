import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelSuggestedMoveScoreTests: XCTestCase {
    private func makeViewModel(board: GameBoard, seed: UInt64 = 7) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testSuggestedMoveMergeScoreOnMergeableBoard() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board)

        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 12)
        XCTAssertTrue(viewModel.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnSlideOnlyBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board)

        XCTAssertNotNil(viewModel.suggestedMoveDirection)
        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 0)
        XCTAssertFalse(viewModel.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnDeadlockedBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let viewModel = makeViewModel(board: board)

        XCTAssertNil(viewModel.suggestedMoveDirection)
        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 0)
        XCTAssertFalse(viewModel.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreUpdatesAfterApplyingSuggestedMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board, seed: 19)

        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 4)
        XCTAssertTrue(viewModel.hasMergeableSuggestedMove)

        viewModel.applySuggestedMove()

        XCTAssertEqual(viewModel.suggestedMoveMergeScore, viewModel.rootState.suggestedMoveMergeScore)
        XCTAssertEqual(viewModel.hasMergeableSuggestedMove, viewModel.rootState.hasMergeableSuggestedMove)
    }
}
#endif
