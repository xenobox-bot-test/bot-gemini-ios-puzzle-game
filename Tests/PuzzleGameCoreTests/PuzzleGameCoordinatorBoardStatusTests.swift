import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardStatusTests: XCTestCase {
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

    func testPlayingStatusMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
        XCTAssertEqual(coordinator.boardStatus, .playing)
    }

    func testWonStatusMatchesRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let coordinator = makeCoordinator(cells: cells, score: 4096)

        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
        XCTAssertEqual(coordinator.boardStatus, .won)
    }

    func testLostStatusMatchesRootState() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 512)

        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
        XCTAssertEqual(coordinator.boardStatus, .lost)
    }

    func testMergeToWinAndUndoUpdateBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        XCTAssertEqual(coordinator.boardStatus, .playing)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardStatus, .won)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
    }
}
