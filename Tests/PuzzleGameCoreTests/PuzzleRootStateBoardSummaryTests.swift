import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardSummaryTests: XCTestCase {
    func testRootStateBoardSummaryMatchesBoardMetrics() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 64))

        XCTAssertEqual(state.boardSummary, GameBoardSummary.from(board: board))
        XCTAssertEqual(state.boardSummary.occupiedCells, 3)
        XCTAssertEqual(state.boardSummary.emptyCells, 13)
        XCTAssertEqual(state.boardSummary.highestTile, 4)
        XCTAssertTrue(state.boardSummary.hasMergeableMove)
    }

    func testRootStateBoardSummaryUpdatesAcrossControllerMovesAndUndo() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var controller = RapidInputController(session: GameSession(board: board, bestScore: 0))
        var generator = SeededGenerator(seed: 321)

        let before = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(before.boardSummary.score, 0)

        _ = controller.submit(.left, generator: &generator)
        let after = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(after.boardSummary.score, 4)
        XCTAssertGreaterThanOrEqual(after.boardSummary.highestTile, 4)

        _ = controller.undo()
        let undone = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(undone.boardSummary, before.boardSummary)
    }
}
