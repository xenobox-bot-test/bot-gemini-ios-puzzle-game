import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardFillPercentageTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardReportsZeroPercent() {
        let state = makeState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardFillPercentage, 0)
        XCTAssertEqual(state.boardFillPercentage, state.boardSummary.fillPercentage)
    }

    func testHalfFilledBoardReportsFiftyPercent() {
        let state = makeState(cells: [
            [2, 4, 8, 16],
            [16, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(state.boardFillPercentage, 50)
        XCTAssertEqual(state.boardFillPercentage, state.boardSummary.fillPercentage)
    }

    func testFullBoardReportsHundredPercent() {
        let state = makeState(cells: Array(repeating: Array(repeating: 2, count: 4), count: 4), score: 300)

        XCTAssertEqual(state.boardFillPercentage, 100)
        XCTAssertEqual(state.boardFillPercentage, state.boardSummary.fillPercentage)
    }

    func testFiveByFiveBoardRoundsPercentage() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[0][1] = 4
        let state = makeState(cells: cells, score: 16)

        XCTAssertEqual(state.boardFillPercentage, 8)
        XCTAssertEqual(state.boardFillPercentage, state.boardSummary.fillPercentage)
    }
}
