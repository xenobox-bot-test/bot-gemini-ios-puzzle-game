import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
    private func makeRootView(state: PuzzleRootState) -> PuzzleRootView {
        PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return makeRootView(state: state)
    }

    func testAllBoardSizeOptionsSingleNonAdjacentCornerAdjacentAndCheckerboard() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertFalse(singleView.boardHasMergeableMove)
            XCTAssertEqual(singleView.boardHasMergeableMove, singleView.state.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let nonAdjacentView = makeRootView(cells: nonAdjacentCells)
            XCTAssertFalse(nonAdjacentView.boardHasMergeableMove)
            XCTAssertEqual(nonAdjacentView.boardHasMergeableMove, nonAdjacentView.state.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let cornerHorizontalView = makeRootView(cells: cornerHorizontalCells)
            XCTAssertTrue(cornerHorizontalView.boardHasMergeableMove)
            XCTAssertEqual(cornerHorizontalView.boardHasMergeableMove, cornerHorizontalView.state.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let cornerVerticalView = makeRootView(cells: cornerVerticalCells)
            XCTAssertTrue(cornerVerticalView.boardHasMergeableMove)
            XCTAssertEqual(cornerVerticalView.boardHasMergeableMove, cornerVerticalView.state.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let checkerboardView = makeRootView(cells: checkerboardCells, score: 256)
            XCTAssertFalse(checkerboardView.boardHasMergeableMove)
            XCTAssertEqual(checkerboardView.boardHasMergeableMove, checkerboardView.state.boardHasMergeableMove)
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

        let initialView = makeRootView(state: coordinator.currentRootState)
        XCTAssertTrue(initialView.boardHasMergeableMove)
        XCTAssertEqual(initialView.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertTrue(afterUndoView.boardHasMergeableMove)
        XCTAssertEqual(afterUndoView.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(newGameView.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)
    }
}
#endif
