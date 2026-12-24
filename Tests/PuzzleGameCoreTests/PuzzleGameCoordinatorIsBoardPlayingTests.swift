import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardPlayingTests: XCTestCase {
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

    func testPlayingBoardReportsTrue() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertTrue(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let coordinator = makeCoordinator(cells: cells, score: 4096)

        XCTAssertFalse(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 512)

        XCTAssertFalse(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)
    }

    func testMergeToWinAndUndoUpdateIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        XCTAssertTrue(coordinator.isBoardPlaying)

        coordinator.submit(.left)
        XCTAssertFalse(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)

        XCTAssertTrue(coordinator.undo())
        XCTAssertTrue(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)
    }
}
