import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardFillRatioTests: XCTestCase {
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

    func testEmptyBoardHasZeroFillRatio() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardMatchesCoordinatorFillRatio() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardFillRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(dispatcher.boardFillRatio, dispatcher.coordinator.boardFillRatio, accuracy: 0.0001)
    }

    func testFullBoardHasFillRatioOne() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(dispatcher.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
