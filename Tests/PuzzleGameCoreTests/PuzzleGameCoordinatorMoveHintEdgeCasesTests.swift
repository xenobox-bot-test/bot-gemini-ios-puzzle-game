import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorMoveHintEdgeCasesTests: XCTestCase {
    func testMoveHintIgnoresShortSwipeAndRestoresAfterValidSwipeAndUndo() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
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
            generator: SeededGenerator(seed: 17)
        )

        XCTAssertNil(coordinator.submitSwipe(SwipeVector(dx: 5, dy: 0)))
        XCTAssertEqual(coordinator.suggestedMoveDirection, .left)
        XCTAssertEqual(coordinator.mergeScore(for: .left), 8)
        XCTAssertEqual(coordinator.mergeScore(for: .up), 0)

        XCTAssertNotNil(coordinator.submitSwipe(SwipeVector(dx: -60, dy: 0)))
        _ = coordinator.flushAll()
        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), coordinator.currentSession.board.mergeScore(for: direction))
        }

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.suggestedMoveDirection, .left)
        XCTAssertEqual(coordinator.mergeScore(for: .left), 8)
    }

    func testMoveHintStaysAlignedAcrossBoardSizeChangeDailyChallengeAndReset() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 23)
        )

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.currentBoardSummary.size, 5)
        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), coordinator.currentSession.board.mergeScore(for: direction))
        }

        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_760_000_000), size: .fourByFour)
        XCTAssertEqual(coordinator.currentBoardSummary.size, 4)
        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), coordinator.currentSession.board.mergeScore(for: direction))
        }

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), coordinator.currentSession.board.mergeScore(for: direction))
        }
    }

    func testMoveHintSurvivesQueuedInputsFlushAll() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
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
            generator: SeededGenerator(seed: 29)
        )

        XCTAssertEqual(coordinator.mergeScore(for: .left), 12)
        _ = coordinator.submit(.left)
        _ = coordinator.submit(.up)
        _ = coordinator.submit(.right)
        _ = coordinator.flushAll()

        XCTAssertEqual(coordinator.suggestedMoveDirection, coordinator.currentSession.board.bestMoveDirection())
        for direction in MoveDirection.allCases {
            XCTAssertEqual(coordinator.mergeScore(for: direction), coordinator.currentSession.board.mergeScore(for: direction))
        }
    }
}
