import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testTiedDirectionsReturnConsistentSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board)

        XCTAssertEqual(viewModel.mergeScore(for: .left), 8)
        XCTAssertEqual(viewModel.mergeScore(for: .right), 8)
        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 8)
        XCTAssertTrue(viewModel.hasMergeableSuggestedMove)
    }

    func testMultiRowMergeAccumulatesSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board)

        XCTAssertEqual(viewModel.suggestedMoveMergeScore, 28)
        XCTAssertTrue(viewModel.hasMergeableSuggestedMove)
        XCTAssertTrue(viewModel.moveHintAccessibilityLabel.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreAndLabel() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let viewModel = makeViewModel(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(viewModel.suggestedMoveMergeScore, 4)
            XCTAssertTrue(viewModel.hasMergeableSuggestedMove)
            XCTAssertTrue(viewModel.moveHintAccessibilityLabel.contains("+4 merge score"))
        }
    }

    func testUndoRestoresSuggestedMoveMergeScoreAndFlag() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let viewModel = makeViewModel(board: board, seed: 42)
        let initialScore = viewModel.suggestedMoveMergeScore
        let initialFlag = viewModel.hasMergeableSuggestedMove

        XCTAssertEqual(initialScore, 12)
        XCTAssertTrue(initialFlag)

        viewModel.applySuggestedMove()
        XCTAssertTrue(viewModel.rootState.canUndo)
        XCTAssertEqual(viewModel.rootState.currentScore, 12)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertEqual(viewModel.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(viewModel.hasMergeableSuggestedMove, initialFlag)
    }
}
#endif
