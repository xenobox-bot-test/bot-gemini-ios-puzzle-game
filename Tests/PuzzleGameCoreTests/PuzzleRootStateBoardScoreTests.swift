import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardScoreTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testZeroScoreMatchesSummaryAndCurrentScore() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let state = makeState(cells: cells, score: 0)

        XCTAssertEqual(state.boardScore, state.boardSummary.score)
        XCTAssertEqual(state.boardScore, state.currentScore)
        XCTAssertEqual(state.boardScore, 0)
    }

    func testPositiveScoreMatchesSummary() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let state = makeState(cells: cells, score: 128)

        XCTAssertEqual(state.boardScore, state.boardSummary.score)
        XCTAssertEqual(state.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let state = makeState(cells: cells, score: 512)

        XCTAssertEqual(state.boardScore, state.boardSummary.score)
        XCTAssertEqual(state.boardScore, 512)
    }

    func testBoardScoreFromControllerMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let session = GameSession(board: GameBoard(cells: cells, score: 256), bestScore: 512)
        let controller = RapidInputController(session: session, maxQueueCapacity: 4)
        let state = PuzzleRootState.from(controller: controller)

        XCTAssertEqual(state.boardScore, state.boardSummary.score)
        XCTAssertEqual(state.boardScore, 256)
        XCTAssertEqual(state.bestScore, 512)
    }
}
