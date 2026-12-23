import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardOccupiedCellsTests: XCTestCase {
    private func makeDispatcher(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardHasZeroOccupiedCells() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardOccupiedCells, 0)
    }

    func testPartiallyFilledBoardMatchesCoordinatorOccupiedCells() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardOccupiedCells, 5)
        XCTAssertEqual(dispatcher.boardOccupiedCells, dispatcher.coordinator.boardOccupiedCells)
    }

    func testFullBoardHasAllCellsOccupied() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(dispatcher.boardOccupiedCells, 16)
    }
}
