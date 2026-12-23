import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyCoordinator = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertEqual(emptyCoordinator.boardHighestTile, 0)
            XCTAssertEqual(emptyCoordinator.boardHighestTile, emptyCoordinator.currentRootState.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleCoordinator = makeCoordinator(cells: singleCells, size: size)
            XCTAssertEqual(singleCoordinator.boardHighestTile, 2)
            XCTAssertEqual(singleCoordinator.boardHighestTile, singleCoordinator.currentRootState.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let duplicateMaxCoordinator = makeCoordinator(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxCoordinator.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxCoordinator.boardHighestTile, duplicateMaxCoordinator.currentRootState.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(coordinator.boardHighestTile, 8)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.boardHighestTile, 16)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.boardHighestTile, 8)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        coordinator.startNewGame()
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)
        XCTAssertGreaterThan(coordinator.boardHighestTile, 0)
    }
}
