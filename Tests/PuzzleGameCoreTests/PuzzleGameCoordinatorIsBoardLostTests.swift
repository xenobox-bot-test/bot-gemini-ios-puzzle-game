import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardLostTests: XCTestCase {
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

        XCTAssertFalse(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let coordinator = makeCoordinator(cells: cells, score: 4096)

        XCTAssertFalse(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 512)

        XCTAssertTrue(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)
    }

    func testLostBoardStartNewGameUpdatesIsBoardLost() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 512)
        XCTAssertTrue(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)

        coordinator.startNewGame()
        XCTAssertFalse(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)
    }
}
