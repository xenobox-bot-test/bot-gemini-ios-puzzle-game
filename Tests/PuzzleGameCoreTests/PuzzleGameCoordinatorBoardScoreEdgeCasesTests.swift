import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardScoreEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zero = makeCoordinator(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zero.boardScore, 0)
            XCTAssertEqual(zero.boardScore, zero.currentRootState.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scored = makeCoordinator(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scored.boardScore, 2048)
            XCTAssertEqual(scored.boardScore, scored.currentRootState.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        let initialScore = coordinator.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(initialScore, coordinator.currentRootState.boardScore)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardScore, 16)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardScore, initialScore)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardScore, 0)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
    }

    func testChangeBoardSizeAndDailyChallengeResetBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(coordinator.boardScore, 512)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.boardScore, 0)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)

        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(coordinator.boardScore, 0)
        XCTAssertEqual(coordinator.boardScore, coordinator.currentRootState.boardScore)
    }
}
