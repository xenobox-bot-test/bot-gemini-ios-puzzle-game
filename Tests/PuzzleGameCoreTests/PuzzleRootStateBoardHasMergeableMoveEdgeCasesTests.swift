import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsSingleNonAdjacentAndCornerAdjacentTiles() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeState(cells: singleCells)
            XCTAssertFalse(singleState.boardHasMergeableMove)
            XCTAssertEqual(singleState.boardHasMergeableMove, singleState.boardSummary.hasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacentState = makeState(cells: nonAdjacentCells)
            XCTAssertFalse(nonAdjacentState.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacentState.boardHasMergeableMove, nonAdjacentState.boardSummary.hasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontalState = makeState(cells: cornerHorizontalCells)
            XCTAssertTrue(cornerHorizontalState.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontalState.boardHasMergeableMove, cornerHorizontalState.boardSummary.hasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVerticalState = makeState(cells: cornerVerticalCells)
            XCTAssertTrue(cornerVerticalState.boardHasMergeableMove)
            XCTAssertEqual(cornerVerticalState.boardHasMergeableMove, cornerVerticalState.boardSummary.hasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboardState = makeState(cells: checkerboardCells, score: 256)
            XCTAssertFalse(checkerboardState.boardHasMergeableMove)
            XCTAssertEqual(checkerboardState.boardHasMergeableMove, checkerboardState.boardSummary.hasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initialState = coordinator.currentRootState
        XCTAssertTrue(initialState.boardHasMergeableMove)
        XCTAssertEqual(initialState.boardHasMergeableMove, initialState.boardSummary.hasMergeableMove)

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardHasMergeableMove, afterMoveState.boardSummary.hasMergeableMove)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertTrue(afterUndoState.boardHasMergeableMove)
        XCTAssertEqual(afterUndoState.boardHasMergeableMove, afterUndoState.boardSummary.hasMergeableMove)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardHasMergeableMove, newGameState.boardSummary.hasMergeableMove)
    }
}
