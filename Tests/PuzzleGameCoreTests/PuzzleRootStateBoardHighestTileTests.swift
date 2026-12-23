import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardHighestTileTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardReportsZeroHighestTile() {
        let state = makeState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardHighestTile, 0)
        XCTAssertEqual(state.boardHighestTile, state.boardSummary.highestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let state = makeState(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(state.boardHighestTile, 64)
        XCTAssertEqual(state.boardHighestTile, state.boardSummary.highestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let state = makeState(cells: cells, score: 4000)

        XCTAssertEqual(state.boardHighestTile, 2048)
        XCTAssertEqual(state.boardHighestTile, state.boardSummary.highestTile)
    }
}
