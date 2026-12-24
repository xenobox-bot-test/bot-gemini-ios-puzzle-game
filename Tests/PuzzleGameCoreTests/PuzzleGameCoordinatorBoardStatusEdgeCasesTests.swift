import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardStatusEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.currentRootState.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeCoordinator(cells: wonCells, size: size, score: 4096)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.currentRootState.boardStatus)

            var lostCells = emptyCells
            for row in 0..<n {
                for col in 0..<n {
                    lostCells[row][col] = (row + col).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeCoordinator(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.currentRootState.boardStatus)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 0)
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardStatus, .won)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardStatus, .won)
        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
    }

    func testChangeBoardSizeAndDailyChallengeResetWonStatusToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let coordinator = makeCoordinator(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertEqual(coordinator.boardStatus, .won)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)

        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertEqual(coordinator.boardStatus, coordinator.currentRootState.boardStatus)
    }
}
