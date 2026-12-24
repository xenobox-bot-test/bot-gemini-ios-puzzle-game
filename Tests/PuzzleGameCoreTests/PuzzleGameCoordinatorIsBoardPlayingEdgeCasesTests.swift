import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardPlayingEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertTrue(playing.isBoardPlaying)
            XCTAssertEqual(playing.isBoardPlaying, playing.currentRootState.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeCoordinator(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(won.isBoardPlaying)
            XCTAssertEqual(won.isBoardPlaying, won.currentRootState.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeCoordinator(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardPlaying)
            XCTAssertEqual(lost.isBoardPlaying, lost.currentRootState.isBoardPlaying)
        }
    }

    func testFullMergeableBoardRemainsPlaying() {
        let cells = [
            [2, 2, 4, 8],
            [16, 32, 64, 128],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 256)

        XCTAssertTrue(coordinator.isBoardFull)
        XCTAssertTrue(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardStatus, .playing)
        XCTAssertTrue(coordinator.isBoardPlaying)
    }

    func testWinUndoAndResetSynchronizeCoordinatorIsBoardPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 1024
        cells[0][1] = 1024
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 0)
        XCTAssertTrue(coordinator.isBoardPlaying)

        coordinator.submit(.left)
        XCTAssertFalse(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)

        XCTAssertTrue(coordinator.undo())
        XCTAssertTrue(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)

        coordinator.startNewGame()
        XCTAssertTrue(coordinator.isBoardPlaying)
        XCTAssertEqual(coordinator.isBoardPlaying, coordinator.currentRootState.isBoardPlaying)
    }
}
