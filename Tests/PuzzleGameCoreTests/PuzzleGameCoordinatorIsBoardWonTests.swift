import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardWonTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testPlayingBoardReportsFalse() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let coordinator = makeCoordinator(cells: cells, score: 4096)

        XCTAssertTrue(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 512)

        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)
    }

    func testMergeToWinUndoAndStartNewGameUpdateIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        XCTAssertFalse(coordinator.isBoardWon)

        coordinator.submit(.left)
        XCTAssertTrue(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)

        XCTAssertTrue(coordinator.undo())
        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)

        coordinator.submit(.left)
        XCTAssertTrue(coordinator.isBoardWon)
        coordinator.startNewGame()
        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)
    }
}
