import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testAllBoardSizeOptionsSingleNonAdjacentCornerAdjacentAndCheckerboard() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeDispatcher(cells: singleCells, size: size)
            XCTAssertFalse(single.boardHasMergeableMove)
            XCTAssertEqual(single.boardHasMergeableMove, single.coordinator.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacent = makeDispatcher(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(nonAdjacent.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacent.boardHasMergeableMove, nonAdjacent.coordinator.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontal = makeDispatcher(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(cornerHorizontal.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontal.boardHasMergeableMove, cornerHorizontal.coordinator.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVertical = makeDispatcher(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cornerVertical.boardHasMergeableMove)
            XCTAssertEqual(cornerVertical.boardHasMergeableMove, cornerVertical.coordinator.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboard = makeDispatcher(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(checkerboard.boardHasMergeableMove)
            XCTAssertEqual(checkerboard.boardHasMergeableMove, checkerboard.coordinator.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertTrue(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)

        dispatcher.dispatch(.undo)
        XCTAssertTrue(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)
    }
}
