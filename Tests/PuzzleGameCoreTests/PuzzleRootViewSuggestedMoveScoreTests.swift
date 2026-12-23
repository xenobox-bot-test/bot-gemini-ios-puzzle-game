import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewSuggestedMoveScoreTests: XCTestCase {
    private func makeRootView(board: GameBoard, onHint: (() -> Void)? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: board.score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: onHint
        )
    }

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
        let view = makeRootView(board: board)

        XCTAssertEqual(view.suggestedMoveMergeScore, 12)
        XCTAssertTrue(view.hasMergeableSuggestedMove)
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
        let view = makeRootView(board: board)

        XCTAssertNotNil(view.suggestedMoveDirection)
        XCTAssertEqual(view.suggestedMoveMergeScore, 0)
        XCTAssertFalse(view.hasMergeableSuggestedMove)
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
        let view = makeRootView(board: board)

        XCTAssertNil(view.suggestedMoveDirection)
        XCTAssertEqual(view.suggestedMoveMergeScore, 0)
        XCTAssertFalse(view.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreRemainsAccurateWithoutHintCallback() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let view = makeRootView(board: board, onHint: nil)

        XCTAssertEqual(view.suggestedMoveMergeScore, 4)
        XCTAssertTrue(view.hasMergeableSuggestedMove)
    }
}
#endif
