import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardSizeTests: XCTestCase {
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

    func testFourByFourBoardSizeMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)

        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
        XCTAssertEqual(coordinator.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive)

        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
        XCTAssertEqual(coordinator.boardSize, 5)
    }

    func testChangeBoardSizeUpdatesBoardSizeProperty() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)
        XCTAssertEqual(coordinator.boardSize, 4)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.boardSize, 5)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)

        coordinator.changeBoardSize(.fourByFour)
        XCTAssertEqual(coordinator.boardSize, 4)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
    }

    func testDailyChallengeUpdatesBoardSizeWhenSizeSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let coordinator = makeCoordinator(cells: cells)
        XCTAssertEqual(coordinator.boardSize, 4)

        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive)
        XCTAssertEqual(coordinator.boardSize, 5)
        XCTAssertEqual(coordinator.boardSize, coordinator.currentRootState.boardSize)
    }
}
