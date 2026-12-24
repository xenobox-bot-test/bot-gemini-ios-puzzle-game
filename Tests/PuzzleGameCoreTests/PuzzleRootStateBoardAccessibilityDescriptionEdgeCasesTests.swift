import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardAccessibilityDescription, emptyState.boardSummary.accessibilityDescription)
            XCTAssertTrue(emptyState.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(emptyState.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeState(cells: singleCells)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleState.boardAccessibilityDescription, singleState.boardSummary.accessibilityDescription)
            XCTAssertTrue(singleState.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(singleState.boardAccessibilityDescription.contains("highest tile 2"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = makeState(cells: fullCells, score: 256)
            XCTAssertEqual(fullState.boardAccessibilityDescription, fullState.boardSummary.accessibilityDescription)
            XCTAssertTrue(fullState.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(fullState.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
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
        XCTAssertEqual(initialState.boardAccessibilityDescription, initialState.boardSummary.accessibilityDescription)
        XCTAssertTrue(initialState.boardAccessibilityDescription.contains("25% full"))
        XCTAssertTrue(initialState.boardAccessibilityDescription.contains("merge available"))

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardAccessibilityDescription, afterMoveState.boardSummary.accessibilityDescription)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertEqual(afterUndoState.boardAccessibilityDescription, initialState.boardAccessibilityDescription)
        XCTAssertEqual(afterUndoState.boardAccessibilityDescription, afterUndoState.boardSummary.accessibilityDescription)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardAccessibilityDescription, newGameState.boardSummary.accessibilityDescription)
        XCTAssertTrue(newGameState.boardAccessibilityDescription.contains("4 by 4 board"))
    }
}
