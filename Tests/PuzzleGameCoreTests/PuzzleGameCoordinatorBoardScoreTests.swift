import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardScoreTests: XCTestCase {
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

    func testZeroScoreMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
        XCTAssertEqual(coordinator.boardScore, 0)
    }

    func testPositiveScoreMatchesRootState() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 128)

        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
        XCTAssertEqual(coordinator.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
        XCTAssertEqual(coordinator.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        XCTAssertEqual(coordinator.boardScore, 0)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardScore, 16)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardScore, 0)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
    }
}
