import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardEmptyCellsTests: XCTestCase {
    private func makeCoordinator(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardHasAllCellsEmpty() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesRootStateEmptyCells() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardEmptyCells, 11)
        XCTAssertEqual(coordinator.boardEmptyCells, coordinator.currentRootState.boardEmptyCells)
    }

    func testFullBoardHasZeroEmptyCells() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(coordinator.boardEmptyCells, 0)
    }
}
