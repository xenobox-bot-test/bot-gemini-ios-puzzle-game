import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardHasMergeableMoveTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardHasNoMergeableMove() {
        let state = makeState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(state.boardHasMergeableMove)
        XCTAssertEqual(state.boardHasMergeableMove, state.boardSummary.hasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontalState = makeState(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontalState.boardHasMergeableMove)
        XCTAssertEqual(horizontalState.boardHasMergeableMove, horizontalState.boardSummary.hasMergeableMove)

        let verticalState = makeState(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(verticalState.boardHasMergeableMove)
        XCTAssertEqual(verticalState.boardHasMergeableMove, verticalState.boardSummary.hasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesHasNoMergeableMove() {
        let state = makeState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(state.boardHasMergeableMove)
        XCTAssertEqual(state.boardHasMergeableMove, state.boardSummary.hasMergeableMove)
    }

    func testFiveByFiveBoardMatchesBoardSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let state = makeState(cells: cells, score: 64)

        XCTAssertTrue(state.boardHasMergeableMove)
        XCTAssertEqual(state.boardHasMergeableMove, state.boardSummary.hasMergeableMove)
    }
}
