import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardEmptyCellsTests: XCTestCase {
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

    func testEmptyBoardHasAllCellsEmpty() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesCoordinatorEmptyCells() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardEmptyCells, 11)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.coordinator.boardEmptyCells)
    }

    func testFullBoardHasZeroEmptyCells() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(dispatcher.boardEmptyCells, 0)
    }
}
