import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardStatusTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: score))
    }

    func testPlayingStatusMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let state = makeState(cells: cells)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .playing)
    }

    func testWonStatusMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let state = makeState(cells: cells, score: 4096)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .won)
    }

    func testLostStatusMatchesSummary() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let state = makeState(cells: cells, score: 512)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .lost)
    }

    func testFiveByFiveBoardStatusFromControllerMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2048
        let session = GameSession(board: GameBoard(cells: cells, score: 256), bestScore: 512)
        let controller = RapidInputController(session: session, maxQueueCapacity: 4)
        let state = PuzzleRootState.from(controller: controller)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .won)
    }
}
