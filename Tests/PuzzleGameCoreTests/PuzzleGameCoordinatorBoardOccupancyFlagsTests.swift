import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardOccupancyFlagsTests: XCTestCase {
    private func makeCoordinator(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(coordinator.isBoardEmpty)
        XCTAssertFalse(coordinator.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(coordinator.isBoardEmpty)
        XCTAssertFalse(coordinator.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(coordinator.isBoardEmpty)
        XCTAssertTrue(coordinator.isBoardFull)
    }
}
