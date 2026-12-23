import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardOccupancyFlagsTests: XCTestCase {
    private func makeDispatcher(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
        return PuzzleGameActionDispatcher(coordinator: coordinator)
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(dispatcher.isBoardEmpty)
        XCTAssertFalse(dispatcher.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(dispatcher.isBoardEmpty)
        XCTAssertFalse(dispatcher.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(dispatcher.isBoardEmpty)
        XCTAssertTrue(dispatcher.isBoardFull)
    }
}
