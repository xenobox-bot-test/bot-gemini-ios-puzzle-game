import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyCoordinator = makeCoordinator(cells: emptyCells, size: size)
            XCTAssertTrue(emptyCoordinator.isBoardEmpty)
            XCTAssertFalse(emptyCoordinator.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleCoordinator = makeCoordinator(cells: singleCells, size: size)
            XCTAssertFalse(singleCoordinator.isBoardEmpty)
            XCTAssertFalse(singleCoordinator.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullCoordinator = makeCoordinator(cells: fullCells, size: size)
            XCTAssertFalse(fullCoordinator.isBoardEmpty)
            XCTAssertTrue(fullCoordinator.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let coordinator = makeCoordinator(cells: cells, score: 100)

        XCTAssertFalse(coordinator.isBoardEmpty)
        XCTAssertFalse(coordinator.isBoardFull)
    }

    func testMergeMoveAndUndoPreserveOccupancyFlagSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let coordinator = makeCoordinator(cells: cells, seed: 13)
        XCTAssertTrue(coordinator.isBoardFull)

        coordinator.submit(.left)
        XCTAssertEqual(coordinator.isBoardFull, coordinator.currentRootState.isBoardFull)
        XCTAssertEqual(coordinator.isBoardEmpty, coordinator.currentRootState.isBoardEmpty)

        XCTAssertTrue(coordinator.undo())
        XCTAssertTrue(coordinator.isBoardFull)
        XCTAssertFalse(coordinator.isBoardEmpty)
    }
}
