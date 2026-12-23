import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardTotalCellsEdgeCasesTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeRootState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardTotalCells, total)
            XCTAssertEqual(emptyState.boardTotalCells, emptyState.boardSummary.totalCells)
            XCTAssertEqual(emptyState.boardOccupiedCells + emptyState.boardEmptyCells, emptyState.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeRootState(cells: singleCells)
            XCTAssertEqual(singleState.boardTotalCells, total)
            XCTAssertEqual(singleState.boardOccupiedCells + singleState.boardEmptyCells, singleState.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = makeRootState(cells: fullCells)
            XCTAssertEqual(fullState.boardTotalCells, total)
            XCTAssertEqual(fullState.boardOccupiedCells + fullState.boardEmptyCells, fullState.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initial = coordinator.currentRootState
        XCTAssertEqual(initial.boardTotalCells, 16)
        XCTAssertEqual(initial.boardOccupiedCells + initial.boardEmptyCells, initial.boardTotalCells)

        coordinator.submit(.left)
        let afterMove = coordinator.currentRootState
        XCTAssertEqual(afterMove.boardTotalCells, 16)
        XCTAssertEqual(afterMove.boardTotalCells, afterMove.boardSummary.totalCells)
        XCTAssertEqual(afterMove.boardOccupiedCells + afterMove.boardEmptyCells, afterMove.boardTotalCells)

        XCTAssertTrue(coordinator.undo())
        let afterUndo = coordinator.currentRootState
        XCTAssertEqual(afterUndo.boardTotalCells, 16)
        XCTAssertEqual(afterUndo.boardOccupiedCells + afterUndo.boardEmptyCells, afterUndo.boardTotalCells)

        coordinator.startNewGame()
        let newGame = coordinator.currentRootState
        XCTAssertEqual(newGame.boardTotalCells, 16)
        XCTAssertEqual(newGame.boardOccupiedCells + newGame.boardEmptyCells, newGame.boardTotalCells)
    }
}
