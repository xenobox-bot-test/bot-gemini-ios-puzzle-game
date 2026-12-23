import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherSuggestedMoveScoreTests: XCTestCase {
    private func makeDispatcher(board: GameBoard, seed: UInt64 = 7) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
        return PuzzleGameActionDispatcher(coordinator: coordinator)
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
        let dispatcher = makeDispatcher(board: board)

        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, 12)
        XCTAssertTrue(dispatcher.hasMergeableSuggestedMove)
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
        let dispatcher = makeDispatcher(board: board)

        XCTAssertNotNil(dispatcher.suggestedMoveDirection)
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, 0)
        XCTAssertFalse(dispatcher.hasMergeableSuggestedMove)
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
        let dispatcher = makeDispatcher(board: board)

        XCTAssertNil(dispatcher.suggestedMoveDirection)
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, 0)
        XCTAssertFalse(dispatcher.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreUpdatesAfterApplySuggestedMoveAndUndo() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let dispatcher = makeDispatcher(board: board, seed: 42)
        let initialScore = dispatcher.suggestedMoveMergeScore
        let initialFlag = dispatcher.hasMergeableSuggestedMove

        dispatcher.dispatch(.applySuggestedMove)
        XCTAssertEqual(dispatcher.currentRootState.currentScore, 12)
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, dispatcher.currentRootState.suggestedMoveMergeScore)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.currentRootState.currentScore, 0)
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(dispatcher.hasMergeableSuggestedMove, initialFlag)
    }
}
