import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardOccupiedCellsTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardHasZeroOccupiedCells() {
        let state = makeRootState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardOccupiedCells, 0)
    }

    func testPartiallyFilledBoardMatchesSummaryOccupiedCells() {
        let state = makeRootState(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardOccupiedCells, 5)
        XCTAssertEqual(state.boardOccupiedCells, state.boardSummary.occupiedCells)
    }

    func testFullBoardHasAllCellsOccupied() {
        let state = makeRootState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(state.boardOccupiedCells, 16)
    }
}
