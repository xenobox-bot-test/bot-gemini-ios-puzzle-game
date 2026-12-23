import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardTotalCellsTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testFourByFourBoardReportsSixteenTotalCells() {
        let state = makeRootState(cells: [
            [0, 0, 0, 0],
            [0, 2, 0, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardTotalCells, 16)
    }

    func testMatchesBoardSummaryTotalCells() {
        let state = makeRootState(cells: [
            [2, 4, 8],
            [0, 16, 0],
            [0, 0, 32]
        ], score: 64)

        XCTAssertEqual(state.boardTotalCells, 9)
        XCTAssertEqual(state.boardTotalCells, state.boardSummary.totalCells)
    }

    func testFullBoardReportsSameTotalCells() {
        let state = makeRootState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(state.boardTotalCells, 16)
        XCTAssertEqual(state.boardTotalCells, state.boardOccupiedCells + state.boardEmptyCells)
    }
}
