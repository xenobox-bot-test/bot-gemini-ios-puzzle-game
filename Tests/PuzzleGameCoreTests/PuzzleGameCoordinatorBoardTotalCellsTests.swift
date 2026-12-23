import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardTotalCellsTests: XCTestCase {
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

    func testFourByFourBoardReportsSixteenTotalCells() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 2, 0, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardTotalCells, 16)
    }

    func testMatchesCurrentRootStateTotalCells() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 8, 0, 0],
            [0, 16, 0, 0, 0],
            [0, 0, 32, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0]
        ], size: .fiveByFive, score: 64)

        XCTAssertEqual(coordinator.boardTotalCells, 25)
        XCTAssertEqual(coordinator.boardTotalCells, coordinator.currentRootState.boardTotalCells)
    }

    func testFullBoardSatisfiesOccupancyInvariant() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(coordinator.boardTotalCells, 16)
        XCTAssertEqual(coordinator.boardTotalCells, coordinator.boardOccupiedCells + coordinator.boardEmptyCells)
    }
}
