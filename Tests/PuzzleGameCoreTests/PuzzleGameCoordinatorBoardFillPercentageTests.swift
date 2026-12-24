import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardFillPercentageTests: XCTestCase {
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

    func testEmptyBoardReportsZeroPercent() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.boardFillPercentage, 0)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyPercent() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 8, 16],
            [16, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(coordinator.boardFillPercentage, 50)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
    }

    func testFullBoardReportsHundredPercent() {
        let coordinator = makeCoordinator(cells: Array(repeating: Array(repeating: 2, count: 4), count: 4), score: 300)

        XCTAssertEqual(coordinator.boardFillPercentage, 100)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
    }

    func testFiveByFiveBoardRoundsPercentage() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[0][1] = 4
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(coordinator.boardFillPercentage, 8)
        XCTAssertEqual(coordinator.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
    }
}
