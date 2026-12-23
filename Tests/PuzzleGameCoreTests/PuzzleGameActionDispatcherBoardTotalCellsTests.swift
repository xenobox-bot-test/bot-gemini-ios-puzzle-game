import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardTotalCellsTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testFourByFourBoardReportsSixteenTotalCells() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 2, 0, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardTotalCells, 16)
    }

    func testFiveByFiveBoardMatchesCoordinatorTotalCells() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 0, 0],
            [0, 16, 0, 0, 0],
            [0, 0, 32, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0]
        ], size: .fiveByFive, score: 64)

        XCTAssertEqual(dispatcher.boardTotalCells, 25)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.coordinator.boardTotalCells)
    }

    func testFullBoardSatisfiesOccupancyInvariant() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(dispatcher.boardTotalCells, 16)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.boardOccupiedCells + dispatcher.boardEmptyCells)
    }
}
