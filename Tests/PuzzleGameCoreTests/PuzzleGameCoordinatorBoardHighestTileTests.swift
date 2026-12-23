import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardHighestTileTests: XCTestCase {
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

    func testEmptyBoardReportsZeroHighestTile() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardHighestTile, 0)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(coordinator.boardHighestTile, 64)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 4000)

        XCTAssertEqual(coordinator.boardHighestTile, 2048)
        XCTAssertEqual(coordinator.boardHighestTile, coordinator.currentRootState.boardHighestTile)
    }
}
