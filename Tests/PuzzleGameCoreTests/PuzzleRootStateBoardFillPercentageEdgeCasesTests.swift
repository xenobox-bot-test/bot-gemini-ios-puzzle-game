import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardFillPercentageEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardFillPercentage, 0)
            XCTAssertEqual(emptyState.boardFillPercentage, emptyState.boardSummary.fillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeState(cells: singleCells)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleState.boardFillPercentage, expectedSingle)
            XCTAssertEqual(singleState.boardFillPercentage, singleState.boardSummary.fillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = makeState(cells: fullCells, score: 256)
            XCTAssertEqual(fullState.boardFillPercentage, 100)
            XCTAssertEqual(fullState.boardFillPercentage, fullState.boardSummary.fillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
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
        XCTAssertEqual(initialState.boardFillPercentage, 25)
        XCTAssertEqual(initialState.boardFillPercentage, initialState.boardSummary.fillPercentage)

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardFillPercentage, afterMoveState.boardSummary.fillPercentage)
        XCTAssertGreaterThanOrEqual(afterMoveState.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(afterMoveState.boardFillPercentage, 100)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertEqual(afterUndoState.boardFillPercentage, 25)
        XCTAssertEqual(afterUndoState.boardFillPercentage, afterUndoState.boardSummary.fillPercentage)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardFillPercentage, newGameState.boardSummary.fillPercentage)
        XCTAssertGreaterThan(newGameState.boardFillPercentage, 0)
    }
}
