import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardWonTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: bestScore ?? score))
    }

    func testPlayingBoardReportsFalse() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells)

        XCTAssertFalse(state.boardSummary.isWon)
        XCTAssertFalse(state.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells, score: 2048)

        XCTAssertTrue(state.boardSummary.isWon)
        XCTAssertTrue(state.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let state = makeState(cells: cells, score: 500)

        XCTAssertFalse(state.boardSummary.isWon)
        XCTAssertFalse(state.isBoardWon)
    }

    func testControllerWinMoveUndoAndResetUpdateIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        var generator = SeededGenerator(seed: 7)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session)

        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardWon)

        _ = controller.submit(.left, generator: &generator)
        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardWon)

        XCTAssertTrue(controller.undo())
        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardWon)

        controller.reset(generator: &generator)
        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardWon)
    }
}
