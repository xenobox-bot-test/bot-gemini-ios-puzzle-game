import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardSummaryTests: XCTestCase {
    func testInitialBoardSummaryMatchesCurrentSessionBoard() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 12)
        )

        let expected = GameBoardSummary.from(board: coordinator.currentSession.board)
        XCTAssertEqual(coordinator.currentBoardSummary, expected)
        XCTAssertEqual(coordinator.currentBoardSummary, coordinator.currentRootState.boardSummary)
        XCTAssertEqual(coordinator.currentBoardSummary.size, 4)
        XCTAssertEqual(coordinator.currentBoardSummary.totalCells, 16)
    }

    func testBoardSummaryUpdatesOnMoveAndRestoresOnUndo() {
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

        let before = coordinator.currentBoardSummary
        XCTAssertEqual(before.score, 0)
        XCTAssertTrue(before.hasMergeableMove)

        _ = coordinator.submit(.left)
        let after = coordinator.currentBoardSummary
        XCTAssertEqual(after.score, 4)
        XCTAssertGreaterThanOrEqual(after.highestTile, 4)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.currentBoardSummary, before)
    }

    func testBoardSummaryReflectsBoardSizeChangeAndNewGame() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 99)
        )

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.currentBoardSummary.size, 5)
        XCTAssertEqual(coordinator.currentBoardSummary.totalCells, 25)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.currentBoardSummary.size, 5)
        XCTAssertEqual(coordinator.currentBoardSummary.score, 0)
        XCTAssertEqual(coordinator.currentBoardSummary.status, .playing)
    }
}
