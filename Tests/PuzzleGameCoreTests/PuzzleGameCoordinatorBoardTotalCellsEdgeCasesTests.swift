import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardTotalCellsEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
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
            let emptyCoordinator = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(emptyCoordinator.boardTotalCells, total)
            XCTAssertEqual(emptyCoordinator.boardTotalCells, emptyCoordinator.currentRootState.boardTotalCells)
            XCTAssertEqual(emptyCoordinator.boardOccupiedCells + emptyCoordinator.boardEmptyCells, emptyCoordinator.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleCoordinator = makeCoordinator(cells: singleCells, size: size)
            XCTAssertEqual(singleCoordinator.boardTotalCells, total)
            XCTAssertEqual(singleCoordinator.boardOccupiedCells + singleCoordinator.boardEmptyCells, singleCoordinator.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullCoordinator = makeCoordinator(cells: fullCells, size: size)
            XCTAssertEqual(fullCoordinator.boardTotalCells, total)
            XCTAssertEqual(fullCoordinator.boardOccupiedCells + fullCoordinator.boardEmptyCells, fullCoordinator.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let coordinator = makeCoordinator(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(coordinator.boardTotalCells, 16)
        XCTAssertEqual(coordinator.boardOccupiedCells + coordinator.boardEmptyCells, coordinator.boardTotalCells)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardTotalCells, 16)
        XCTAssertEqual(coordinator.boardTotalCells, coordinator.currentRootState.boardTotalCells)
        XCTAssertEqual(coordinator.boardOccupiedCells + coordinator.boardEmptyCells, coordinator.boardTotalCells)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardTotalCells, 16)
        XCTAssertEqual(coordinator.boardOccupiedCells + coordinator.boardEmptyCells, coordinator.boardTotalCells)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardTotalCells, 16)
        XCTAssertEqual(coordinator.boardTotalCells, coordinator.currentRootState.boardTotalCells)
        XCTAssertEqual(coordinator.boardOccupiedCells + coordinator.boardEmptyCells, coordinator.boardTotalCells)
    }
}
