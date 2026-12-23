import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardFillRatioTests: XCTestCase {
    private func makeCoordinator(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardHasZeroFillRatio() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardMatchesRootStateFillRatio() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardFillRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(coordinator.boardFillRatio, coordinator.currentRootState.boardFillRatio, accuracy: 0.0001)
    }

    func testFullBoardHasFillRatioOne() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(coordinator.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
