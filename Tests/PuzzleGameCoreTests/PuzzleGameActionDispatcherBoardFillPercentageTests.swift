import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardFillPercentageTests: XCTestCase {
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

    func testEmptyBoardReportsZeroPercent() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardFillPercentage, 0)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyPercent() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 8, 16],
            [16, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(dispatcher.boardFillPercentage, 50)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
    }

    func testFullBoardReportsHundredPercent() {
        let dispatcher = makeDispatcher(cells: Array(repeating: Array(repeating: 2, count: 4), count: 4), score: 300)

        XCTAssertEqual(dispatcher.boardFillPercentage, 100)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
    }

    func testFiveByFiveBoardRoundsPercentage() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[0][1] = 4
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(dispatcher.boardFillPercentage, 8)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
    }
}
