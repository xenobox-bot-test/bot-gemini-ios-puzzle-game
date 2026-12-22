import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardSummaryEdgeCasesTests: XCTestCase {
    func testCurrentBoardSummaryUpdatesAfterQueuedInputsAndFlushAll() {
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
            maxQueueCapacity: 4,
            generator: SeededGenerator(seed: 31)
        )

        _ = coordinator.submit(.left)
        let afterFirstMove = coordinator.currentBoardSummary
        XCTAssertEqual(afterFirstMove.score, 12)
        XCTAssertEqual(afterFirstMove, GameBoardSummary.from(board: coordinator.currentSession.board))

        _ = coordinator.submit(.up)
        _ = coordinator.submit(.left)
        _ = coordinator.flushAll()

        let afterFlush = coordinator.currentBoardSummary
        XCTAssertEqual(afterFlush, GameBoardSummary.from(board: coordinator.currentSession.board))
        XCTAssertEqual(afterFlush, coordinator.currentRootState.boardSummary)
        XCTAssertEqual(afterFlush.occupiedCells + afterFlush.emptyCells, afterFlush.totalCells)
    }

    func testCurrentBoardSummaryIgnoresShortSwipeAndTracksValidSwipe() {
        let board = GameBoard(
            cells: [
                [0, 2, 0, 2],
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
            generator: SeededGenerator(seed: 42)
        )

        let before = coordinator.currentBoardSummary
        XCTAssertNil(coordinator.submitSwipe(SwipeVector(dx: 1, dy: 0)))
        XCTAssertEqual(coordinator.currentBoardSummary, before)

        let result = coordinator.submitSwipe(SwipeVector(dx: -100, dy: 0))
        XCTAssertNotNil(result)
        XCTAssertEqual(coordinator.currentBoardSummary.score, 4)
        XCTAssertEqual(coordinator.currentBoardSummary, GameBoardSummary.from(board: coordinator.currentSession.board))
    }

    func testCurrentBoardSummaryMatchesDailyChallengeAndResetLifecycle() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 77)
        )

        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        coordinator.startDailyChallenge(date: fixedDate, size: .fiveByFive)
        let dailySummary = coordinator.currentBoardSummary
        XCTAssertEqual(dailySummary.size, 5)
        XCTAssertEqual(dailySummary.totalCells, 25)
        XCTAssertEqual(dailySummary.score, 0)
        XCTAssertEqual(dailySummary.status, .playing)
        XCTAssertEqual(dailySummary, GameBoardSummary.from(board: coordinator.currentSession.board))

        coordinator.changeBoardSize(.fourByFour)
        XCTAssertEqual(coordinator.currentBoardSummary.size, 4)
        XCTAssertEqual(coordinator.currentBoardSummary.totalCells, 16)
        XCTAssertFalse(coordinator.undo())

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.currentBoardSummary.score, 0)
        XCTAssertEqual(coordinator.currentBoardSummary, coordinator.currentRootState.boardSummary)
    }
}
