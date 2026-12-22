import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorMoveHintTests: XCTestCase {
    func testSuggestedMoveDirectionAndMergeScoreMatchCurrentBoard() {
        let board = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 11)
        )

        XCTAssertEqual(coordinator.mergeScore(for: .up), 32)
        XCTAssertEqual(coordinator.mergeScore(for: .down), 32)
        XCTAssertEqual(coordinator.mergeScore(for: .left), 4)
        XCTAssertEqual(coordinator.mergeScore(for: .right), 4)
        XCTAssertEqual(coordinator.suggestedMoveDirection, .up)
    }

    func testSuggestedMoveDirectionUpdatesOnMoveAndRestoresOnUndo() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 7)
        )

        XCTAssertEqual(coordinator.suggestedMoveDirection, .left)
        XCTAssertEqual(coordinator.mergeScore(for: .left), 4)

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.suggestedMoveDirection, .left)
        XCTAssertEqual(coordinator.mergeScore(for: .left), 4)
    }

    func testSuggestedMoveDirectionIsNilOnDeadlockedBoard() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 120
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 120))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 3)
        )

        XCTAssertNil(coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), 0)
        }
    }
}
