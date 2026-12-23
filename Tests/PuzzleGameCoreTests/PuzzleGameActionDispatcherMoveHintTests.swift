import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherMoveHintTests: XCTestCase {
    func testDispatcherExposesMoveHintHelpersMatchingCoordinator() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 33)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        XCTAssertEqual(dispatcher.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(dispatcher.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }
    }

    func testApplySuggestedMoveDispatchesBestDirectionAndUpdatesState() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 44)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        let initialBoard = dispatcher.currentRootState.board
        let expectedDirection = dispatcher.suggestedMoveDirection
        XCTAssertNotNil(expectedDirection)

        let updatedState = dispatcher.dispatch(.applySuggestedMove)
        XCTAssertEqual(updatedState, dispatcher.currentRootState)
        XCTAssertTrue(updatedState.canUndo)
        XCTAssertNotEqual(updatedState.board, initialBoard)
    }

    func testApplySuggestedMoveOnDeadlockedBoardIsNoOp() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSessionSnapshot(board: deadlockedBoard, bestScore: 500, size: .fourByFour))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 55)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        XCTAssertNil(dispatcher.suggestedMoveDirection)
        let after = dispatcher.dispatch(.applySuggestedMove)
        XCTAssertEqual(after.board, deadlockedBoard)
        XCTAssertEqual(after.currentScore, 500)
        XCTAssertFalse(after.canUndo)
    }
}
