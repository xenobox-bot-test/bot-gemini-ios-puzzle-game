import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardHighestTileTests: XCTestCase {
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

    func testEmptyBoardReportsZeroHighestTile() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardHighestTile, 0)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(dispatcher.boardHighestTile, 64)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive, score: 4000)

        XCTAssertEqual(dispatcher.boardHighestTile, 2048)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)
    }
}
