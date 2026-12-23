import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherMoveHintEdgeCasesTests: XCTestCase {
    func testConsecutiveApplySuggestedMoveAndFlushQueueStayConsistent() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 12)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        _ = dispatcher.dispatch(.applySuggestedMove)
        _ = dispatcher.dispatch(.applySuggestedMove)
        let flushed = dispatcher.dispatch(.flushQueue)

        XCTAssertEqual(flushed, dispatcher.currentRootState)
        XCTAssertEqual(dispatcher.suggestedMoveDirection, flushed.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(dispatcher.mergeScore(for: direction), flushed.mergeScore(for: direction))
        }
    }

    func testApplySuggestedMoveUndoAndStartNewGame() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 19)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        let initialBoard = dispatcher.currentRootState.board
        let initialHint = dispatcher.suggestedMoveDirection
        XCTAssertNotNil(initialHint)

        _ = dispatcher.dispatch(.applySuggestedMove)
        XCTAssertTrue(dispatcher.currentRootState.canUndo)

        let undone = dispatcher.dispatch(.undo)
        XCTAssertEqual(undone.board, initialBoard)
        XCTAssertEqual(dispatcher.suggestedMoveDirection, initialHint)

        let restarted = dispatcher.dispatch(.startNewGame)
        XCTAssertFalse(restarted.canUndo)
        XCTAssertEqual(dispatcher.suggestedMoveDirection, restarted.board.bestMoveDirection())
    }

    func testBoardSizeSelectionUpdatesMoveHintHelpers() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 27)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        for size in [BoardSizeOption.threeByThree, BoardSizeOption.fiveByFive] {
            let state = dispatcher.dispatch(.selectBoardSize(size))
            XCTAssertEqual(state.selectedSize, size)
            XCTAssertEqual(dispatcher.suggestedMoveDirection, coordinator.suggestedMoveDirection)
            XCTAssertEqual(dispatcher.suggestedMoveDirection, state.board.bestMoveDirection())
            for direction in MoveDirection.allCases {
                XCTAssertEqual(dispatcher.mergeScore(for: direction), coordinator.mergeScore(for: direction))
            }
        }
    }

    func testApplySuggestedMoveOnEmptyBoardIsNoOp() {
        let emptyBoard = GameBoard(
            cells: Array(repeating: Array(repeating: 0, count: 4), count: 4),
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: emptyBoard, bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 31)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        XCTAssertNil(dispatcher.suggestedMoveDirection)
        let after = dispatcher.dispatch(.applySuggestedMove)
        XCTAssertEqual(after.board, emptyBoard)
        XCTAssertEqual(after.currentScore, 0)
        XCTAssertFalse(after.canUndo)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(dispatcher.mergeScore(for: direction), 0)
        }
    }
}
