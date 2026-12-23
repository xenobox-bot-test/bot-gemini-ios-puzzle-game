import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateSuggestedMoveScoreTests: XCTestCase {
    func testSuggestedMoveMergeScoreOnMergeableBoard() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

        XCTAssertEqual(state.suggestedMoveMergeScore, 12)
        XCTAssertTrue(state.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnSlideOnlyBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

        XCTAssertNotNil(state.suggestedMoveDirection)
        XCTAssertEqual(state.suggestedMoveMergeScore, 0)
        XCTAssertFalse(state.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnDeadlockedBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 200))

        XCTAssertNil(state.suggestedMoveDirection)
        XCTAssertEqual(state.suggestedMoveMergeScore, 0)
        XCTAssertFalse(state.hasMergeableSuggestedMove)
    }
}
