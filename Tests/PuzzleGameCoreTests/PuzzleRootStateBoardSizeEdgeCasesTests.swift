import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardSizeEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardSize, n)
            XCTAssertEqual(emptyState.boardSize, emptyState.selectedSize.rawValue)
            XCTAssertEqual(emptyState.boardSize, emptyState.boardSummary.size)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeState(cells: singleCells)
            XCTAssertEqual(singleState.boardSize, n)
            XCTAssertEqual(singleState.boardSize, singleState.boardSummary.size)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = makeState(cells: fullCells, score: 256)
            XCTAssertEqual(fullState.boardSize, n)
            XCTAssertEqual(fullState.boardSize, fullState.boardSummary.size)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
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
        XCTAssertEqual(initialState.boardSize, 4)
        XCTAssertEqual(initialState.boardSize, initialState.boardSummary.size)

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardSize, 4)
        XCTAssertEqual(afterMoveState.boardSize, afterMoveState.boardSummary.size)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertEqual(afterUndoState.boardSize, initialState.boardSize)
        XCTAssertEqual(afterUndoState.boardSize, afterUndoState.boardSummary.size)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardSize, 4)
        XCTAssertEqual(newGameState.boardSize, newGameState.boardSummary.size)
    }

    func testBoardSizeRemainsConsistentThroughRapidInputController() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let cells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
            let controller = RapidInputController(session: session, maxQueueCapacity: 4)
            let state = PuzzleRootState.from(controller: controller)
            XCTAssertEqual(state.boardSize, n)
            XCTAssertEqual(state.boardSize, state.boardSummary.size)
            XCTAssertEqual(state.boardSize, state.selectedSize.rawValue)
        }
    }
}
