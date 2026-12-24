import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardWonEdgeCasesTests: XCTestCase {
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
            XCTAssertFalse(playing.isBoardWon)
            XCTAssertEqual(playing.isBoardWon, playing.currentRootState.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeCoordinator(cells: wonCells, size: size, score: 2048)
            XCTAssertTrue(won.isBoardWon)
            XCTAssertEqual(won.isBoardWon, won.currentRootState.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeCoordinator(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardWon)
            XCTAssertEqual(lost.isBoardWon, lost.currentRootState.isBoardWon)
        }
    }

    func testFullMergeableBoardRemainsNotWon() {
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
        XCTAssertFalse(coordinator.isBoardWon)
    }

    func testWinUndoAndResetSynchronizeCoordinatorIsBoardWon() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 1024
        cells[0][1] = 1024
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 0)
        XCTAssertFalse(coordinator.isBoardWon)

        coordinator.submit(.left)
        XCTAssertTrue(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)

        XCTAssertTrue(coordinator.undo())
        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)

        coordinator.startNewGame()
        XCTAssertFalse(coordinator.isBoardWon)
        XCTAssertEqual(coordinator.isBoardWon, coordinator.currentRootState.isBoardWon)
    }
}
