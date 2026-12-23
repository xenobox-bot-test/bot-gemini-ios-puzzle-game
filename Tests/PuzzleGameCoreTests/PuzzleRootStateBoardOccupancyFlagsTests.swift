import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardOccupancyFlagsTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let state = makeState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(state.isBoardEmpty)
        XCTAssertFalse(state.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let state = makeState(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(state.isBoardEmpty)
        XCTAssertFalse(state.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let state = makeState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(state.isBoardEmpty)
        XCTAssertTrue(state.isBoardFull)
    }
}
