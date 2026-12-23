import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorSuggestedMoveScoreTests: XCTestCase {
    private func makeCoordinator(board: GameBoard, seed: UInt64 = 7) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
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
        let coordinator = makeCoordinator(board: board)

        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 12)
        XCTAssertTrue(coordinator.hasMergeableSuggestedMove)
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
        let coordinator = makeCoordinator(board: board)

        XCTAssertNotNil(coordinator.suggestedMoveDirection)
        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 0)
        XCTAssertFalse(coordinator.hasMergeableSuggestedMove)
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
        let coordinator = makeCoordinator(board: board)

        XCTAssertNil(coordinator.suggestedMoveDirection)
        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 0)
        XCTAssertFalse(coordinator.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreUpdatesAfterSubmittingSuggestedMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let coordinator = makeCoordinator(board: board, seed: 19)

        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 4)
        XCTAssertTrue(coordinator.hasMergeableSuggestedMove)

        if let direction = coordinator.suggestedMoveDirection {
            coordinator.submit(direction)
        }

        XCTAssertEqual(coordinator.suggestedMoveMergeScore, coordinator.currentRootState.suggestedMoveMergeScore)
        XCTAssertEqual(coordinator.hasMergeableSuggestedMove, coordinator.currentRootState.hasMergeableSuggestedMove)
    }
}
