import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardEmptyCellsTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardHasAllCellsEmpty() {
        let state = makeRootState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesSummaryEmptyCells() {
        let state = makeRootState(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardEmptyCells, 11)
        XCTAssertEqual(state.boardEmptyCells, state.boardSummary.emptyCells)
    }

    func testFullBoardHasZeroEmptyCells() {
        let state = makeRootState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(state.boardEmptyCells, 0)
    }
}
