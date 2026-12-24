import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardScoreEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let resolvedBest = bestScore ?? score
        return PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: resolvedBest))
    }

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zeroState = makeState(cells: emptyCells, score: 0, bestScore: 100)
            XCTAssertEqual(zeroState.boardScore, 0)
            XCTAssertEqual(zeroState.boardScore, zeroState.boardSummary.score)
            XCTAssertEqual(zeroState.boardScore, zeroState.currentScore)
            XCTAssertEqual(zeroState.bestScore, 100)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scoredState = makeState(cells: fullCells, score: 2048, bestScore: 4096)
            XCTAssertEqual(scoredState.boardScore, 2048)
            XCTAssertEqual(scoredState.boardScore, scoredState.boardSummary.score)
            XCTAssertEqual(scoredState.boardScore, scoredState.currentScore)
            XCTAssertEqual(scoredState.bestScore, 4096)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardScoreSynchronization() {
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
        XCTAssertEqual(initialState.boardScore, 0)
        XCTAssertEqual(initialState.boardScore, initialState.boardSummary.score)

        coordinator.submit(.left)
        let afterMoveState = coordinator.currentRootState
        XCTAssertEqual(afterMoveState.boardScore, 16)
        XCTAssertEqual(afterMoveState.boardScore, afterMoveState.boardSummary.score)
        XCTAssertEqual(afterMoveState.boardScore, afterMoveState.currentScore)

        XCTAssertTrue(coordinator.undo())
        let afterUndoState = coordinator.currentRootState
        XCTAssertEqual(afterUndoState.boardScore, initialState.boardScore)
        XCTAssertEqual(afterUndoState.boardScore, afterUndoState.boardSummary.score)

        coordinator.startNewGame()
        let newGameState = coordinator.currentRootState
        XCTAssertEqual(newGameState.boardScore, 0)
        XCTAssertEqual(newGameState.boardScore, newGameState.boardSummary.score)
    }

    func testBoardScoreRemainsConsistentThroughRapidInputController() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let cells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let session = GameSession(board: GameBoard(cells: cells, score: 64), bestScore: 128)
            let controller = RapidInputController(session: session, maxQueueCapacity: 4)
            let state = PuzzleRootState.from(controller: controller)
            XCTAssertEqual(state.boardScore, 64)
            XCTAssertEqual(state.boardScore, state.boardSummary.score)
            XCTAssertEqual(state.boardScore, state.currentScore)
        }
    }
}
