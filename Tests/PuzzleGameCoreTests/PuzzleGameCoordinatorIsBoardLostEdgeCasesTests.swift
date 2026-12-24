import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorIsBoardLostEdgeCasesTests: XCTestCase {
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
            XCTAssertFalse(playing.isBoardLost)
            XCTAssertEqual(playing.isBoardLost, playing.currentRootState.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeCoordinator(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(won.isBoardLost)
            XCTAssertEqual(won.isBoardLost, won.currentRootState.isBoardLost)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeCoordinator(cells: lostCells, size: size, score: 512)
            XCTAssertTrue(lost.isBoardLost)
            XCTAssertEqual(lost.isBoardLost, lost.currentRootState.isBoardLost)
        }
    }

    func testFullMergeableBoardRemainsNotLost() {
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
        XCTAssertFalse(coordinator.isBoardLost)
    }

    func testFiveByFiveLostAndStartNewGameSynchronizeCoordinatorIsBoardLost() {
        let lostCells = (0..<5).map { r in
            (0..<5).map { c in
                ((r + c) % 2 == 0) ? 2 : 4
            }
        }
        let coordinator = makeCoordinator(cells: lostCells, size: .fiveByFive, score: 1024)
        XCTAssertTrue(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)

        coordinator.startNewGame()
        XCTAssertFalse(coordinator.isBoardLost)
        XCTAssertEqual(coordinator.isBoardLost, coordinator.currentRootState.isBoardLost)
    }
}
