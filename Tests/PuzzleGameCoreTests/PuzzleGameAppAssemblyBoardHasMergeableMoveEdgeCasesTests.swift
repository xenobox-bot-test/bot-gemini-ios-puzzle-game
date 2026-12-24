import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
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
            let single = makeAssembly(cells: singleCells, size: size)
            XCTAssertFalse(single.boardHasMergeableMove)
            XCTAssertEqual(single.boardHasMergeableMove, single.gameViewModel.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacent = makeAssembly(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(nonAdjacent.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacent.boardHasMergeableMove, nonAdjacent.gameViewModel.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontal = makeAssembly(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(cornerHorizontal.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontal.boardHasMergeableMove, cornerHorizontal.gameViewModel.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVertical = makeAssembly(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cornerVertical.boardHasMergeableMove)
            XCTAssertEqual(cornerVertical.boardHasMergeableMove, cornerVertical.gameViewModel.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboard = makeAssembly(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(checkerboard.boardHasMergeableMove)
            XCTAssertEqual(checkerboard.boardHasMergeableMove, checkerboard.gameViewModel.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)

        XCTAssertTrue(assembly.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.rootState.boardHasMergeableMove)

        assembly.gameViewModel.send(.undo)
        XCTAssertTrue(assembly.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.rootState.boardHasMergeableMove)
    }
}
#endif
