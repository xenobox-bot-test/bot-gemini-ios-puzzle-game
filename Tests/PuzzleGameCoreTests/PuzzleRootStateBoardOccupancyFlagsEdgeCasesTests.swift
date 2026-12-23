import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: emptyCells, score: 0), bestScore: 0))
            XCTAssertTrue(emptyState.isBoardEmpty)
            XCTAssertFalse(emptyState.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: singleCells, score: 0), bestScore: 0))
            XCTAssertFalse(singleState.isBoardEmpty)
            XCTAssertFalse(singleState.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: fullCells, score: 0), bestScore: 0))
            XCTAssertFalse(fullState.isBoardEmpty)
            XCTAssertTrue(fullState.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: 100), bestScore: 100))

        XCTAssertFalse(state.isBoardEmpty)
        XCTAssertFalse(state.isBoardFull)
    }

    func testMergeMoveAndUndoToggleIsBoardFullOnAlmostDeadlockedBoard() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        var session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        let initialState = PuzzleRootState.from(session: session)
        XCTAssertTrue(initialState.isBoardFull)

        var generator = SeededGenerator(seed: 13)
        _ = session.applyMove(.left, generator: &generator)
        let afterMoveState = PuzzleRootState.from(session: session)
        XCTAssertEqual(afterMoveState.isBoardFull, afterMoveState.boardSummary.isFull)
        XCTAssertEqual(afterMoveState.isBoardEmpty, afterMoveState.boardSummary.isEmpty)

        XCTAssertTrue(session.undo())
        let afterUndoState = PuzzleRootState.from(session: session)
        XCTAssertTrue(afterUndoState.isBoardFull)
        XCTAssertFalse(afterUndoState.isBoardEmpty)
    }
}
