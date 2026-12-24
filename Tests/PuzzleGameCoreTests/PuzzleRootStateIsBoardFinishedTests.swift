import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardFinishedTests: XCTestCase {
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

        XCTAssertFalse(state.boardSummary.isFinished)
        XCTAssertFalse(state.isBoardFinished)
    }

    func testWonBoardReportsTrue() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells, score: 2048)

        XCTAssertTrue(state.boardSummary.isFinished)
        XCTAssertTrue(state.isBoardFinished)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let state = makeState(cells: cells, score: 500)

        XCTAssertTrue(state.boardSummary.isFinished)
        XCTAssertTrue(state.isBoardFinished)
    }

    func testControllerFinishedBoardResetUpdatesIsBoardFinished() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        var generator = SeededGenerator(seed: 7)
        let session = GameSession(board: GameBoard(cells: cells, score: 500), bestScore: 500)
        var controller = RapidInputController(session: session)

        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardFinished)

        controller.reset(generator: &generator)
        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardFinished)
    }
}
