import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardFillRatioTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardHasZeroFillRatio() {
        let state = makeRootState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardMatchesSummaryFillRatio() {
        let state = makeRootState(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardFillRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(state.boardFillRatio, state.boardSummary.fillRatio, accuracy: 0.0001)
    }

    func testFullBoardHasFillRatioOne() {
        let state = makeRootState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(state.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
