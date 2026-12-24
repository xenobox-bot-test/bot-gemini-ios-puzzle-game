import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testAllBoardSizeOptionsSingleNonAdjacentCornerAdjacentAndCheckerboard() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeCoordinator(cells: singleCells, size: size)
            XCTAssertFalse(single.boardHasMergeableMove)
            XCTAssertEqual(single.boardHasMergeableMove, single.currentRootState.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacent = makeCoordinator(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(nonAdjacent.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacent.boardHasMergeableMove, nonAdjacent.currentRootState.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontal = makeCoordinator(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(cornerHorizontal.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontal.boardHasMergeableMove, cornerHorizontal.currentRootState.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVertical = makeCoordinator(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cornerVertical.boardHasMergeableMove)
            XCTAssertEqual(cornerVertical.boardHasMergeableMove, cornerVertical.currentRootState.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboard = makeCoordinator(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(checkerboard.boardHasMergeableMove)
            XCTAssertEqual(checkerboard.boardHasMergeableMove, checkerboard.currentRootState.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertTrue(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        XCTAssertTrue(coordinator.undo())
        XCTAssertTrue(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)
    }
}
