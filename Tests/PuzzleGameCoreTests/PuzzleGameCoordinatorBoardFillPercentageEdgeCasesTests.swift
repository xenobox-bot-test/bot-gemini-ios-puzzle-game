import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardFillPercentageEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardFillPercentage, 0)
            XCTAssertEqual(empty.boardFillPercentage, empty.currentRootState.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeCoordinator(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardFillPercentage, expectedSingle)
            XCTAssertEqual(single.boardFillPercentage, single.currentRootState.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeCoordinator(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardFillPercentage, 100)
            XCTAssertEqual(full.boardFillPercentage, full.currentRootState.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertEqual(coordinator.boardFillPercentage, 25)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(coordinator.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(coordinator.boardFillPercentage, 100)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardFillPercentage, 25)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
        XCTAssertGreaterThan(coordinator.boardFillPercentage, 0)
    }
}
