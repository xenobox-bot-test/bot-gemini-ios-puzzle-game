import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    func testTiedDirectionsReturnConsistentSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

        XCTAssertEqual(state.mergeScore(for: .left), 8)
        XCTAssertEqual(state.mergeScore(for: .right), 8)
        XCTAssertEqual(state.suggestedMoveMergeScore, 8)
        XCTAssertTrue(state.hasMergeableSuggestedMove)
    }

    func testMultiRowMergeAccumulatesSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

        XCTAssertEqual(state.suggestedMoveMergeScore, 28)
        XCTAssertTrue(state.hasMergeableSuggestedMove)
        XCTAssertTrue(state.moveHintAccessibilityLabel.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreAndLabel() {
        for size in BoardSizeOption.allCases {
            let cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            var mergeCells = cells
            mergeCells[0][0] = 2
            mergeCells[0][1] = 2
            let board = GameBoard(cells: mergeCells, score: 0)
            let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

            XCTAssertEqual(state.suggestedMoveMergeScore, 4)
            XCTAssertTrue(state.hasMergeableSuggestedMove)
            XCTAssertTrue(state.moveHintAccessibilityLabel.contains("+4 merge score"))
        }
    }

    func testSuggestedMoveMergeScoreUpdatesAfterApplyingMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var session = GameSession(board: board, bestScore: 0)
        let initialState = PuzzleRootState.from(session: session)
        XCTAssertEqual(initialState.suggestedMoveMergeScore, 4)
        XCTAssertTrue(initialState.hasMergeableSuggestedMove)

        var generator = SeededGenerator(seed: 191)
        _ = session.applyMove(.left, generator: &generator)
        let updatedState = PuzzleRootState.from(session: session)
        XCTAssertEqual(updatedState.currentScore, 4)
        XCTAssertEqual(updatedState.suggestedMoveMergeScore, 0)
        XCTAssertFalse(updatedState.hasMergeableSuggestedMove)
    }
}
