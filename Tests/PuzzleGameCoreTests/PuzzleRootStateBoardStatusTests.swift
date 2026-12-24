import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardStatusTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, status: GameStatus = .playing) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score, status: status)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: score))
    }

    func testPlayingStatusMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let state = makeState(cells: cells, status: .playing)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .playing)
    }

    func testWonStatusMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let state = makeState(cells: cells, score: 4096, status: .won)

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
        let state = makeState(cells: cells, score: 512, status: .lost)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .lost)
    }

    func testFiveByFiveBoardStatusFromControllerMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let session = GameSession(board: GameBoard(cells: cells, score: 256, status: .won), bestScore: 512)
        let controller = RapidInputController(session: session, maxQueueCapacity: 4)
        let state = PuzzleRootState.from(controller: controller)

        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
        XCTAssertEqual(state.boardStatus, .won)
    }
}
