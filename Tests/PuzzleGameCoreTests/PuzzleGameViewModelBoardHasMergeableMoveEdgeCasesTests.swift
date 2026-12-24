import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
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
            let single = makeViewModel(cells: singleCells, size: size)
            XCTAssertFalse(single.boardHasMergeableMove)
            XCTAssertEqual(single.boardHasMergeableMove, single.rootState.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacent = makeViewModel(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(nonAdjacent.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacent.boardHasMergeableMove, nonAdjacent.rootState.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontal = makeViewModel(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(cornerHorizontal.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontal.boardHasMergeableMove, cornerHorizontal.rootState.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVertical = makeViewModel(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cornerVertical.boardHasMergeableMove)
            XCTAssertEqual(cornerVertical.boardHasMergeableMove, cornerVertical.rootState.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboard = makeViewModel(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(checkerboard.boardHasMergeableMove)
            XCTAssertEqual(checkerboard.boardHasMergeableMove, checkerboard.rootState.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells)

        XCTAssertTrue(viewModel.boardHasMergeableMove)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)

        viewModel.send(.undo)
        XCTAssertTrue(viewModel.boardHasMergeableMove)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)
    }
}
#endif
