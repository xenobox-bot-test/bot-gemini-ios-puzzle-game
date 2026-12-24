import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardPlayingTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: bestScore ?? score))
    }

    func testPlayingBoardReportsTrue() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells)

        XCTAssertTrue(state.boardSummary.isPlaying)
        XCTAssertTrue(state.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells, score: 2048)

        XCTAssertFalse(state.boardSummary.isPlaying)
        XCTAssertFalse(state.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let state = makeState(cells: cells, score: 500)

        XCTAssertFalse(state.boardSummary.isPlaying)
        XCTAssertFalse(state.isBoardPlaying)
    }

    func testControllerWinMoveUndoAndResetUpdateIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        var generator = SeededGenerator(seed: 7)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session)

        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardPlaying)

        _ = controller.submit(.left, generator: &generator)
        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardPlaying)

        XCTAssertTrue(controller.undo())
        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardPlaying)

        controller.reset(generator: &generator)
        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardPlaying)
    }
}
