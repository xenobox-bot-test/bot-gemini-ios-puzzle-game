import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testAllBoardSizeOptionsSingleNonAdjacentCornerAdjacentAndCheckerboard() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (sVM, sScreen) = makePair(cells: singleCells, size: size)
            XCTAssertFalse(sScreen.boardHasMergeableMove)
            XCTAssertEqual(sScreen.boardHasMergeableMove, sVM.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let (naVM, naScreen) = makePair(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(naScreen.boardHasMergeableMove)
            XCTAssertEqual(naScreen.boardHasMergeableMove, naVM.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let (chVM, chScreen) = makePair(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(chScreen.boardHasMergeableMove)
            XCTAssertEqual(chScreen.boardHasMergeableMove, chVM.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let (cvVM, cvScreen) = makePair(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cvScreen.boardHasMergeableMove)
            XCTAssertEqual(cvScreen.boardHasMergeableMove, cvVM.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let (cbVM, cbScreen) = makePair(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(cbScreen.boardHasMergeableMove)
            XCTAssertEqual(cbScreen.boardHasMergeableMove, cbVM.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells)

        XCTAssertTrue(screen.boardHasMergeableMove)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)

        viewModel.send(.undo)
        XCTAssertTrue(screen.boardHasMergeableMove)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)
    }
}
#endif
