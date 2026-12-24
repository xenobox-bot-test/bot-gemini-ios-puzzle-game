import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardSizeTests: XCTestCase {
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

    func testFourByFourBoardSizeMatchesCoordinator() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
        XCTAssertEqual(dispatcher.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesCoordinator() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive)

        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
        XCTAssertEqual(dispatcher.boardSize, 5)
    }

    func testSelectBoardSizeActionUpdatesBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)
        XCTAssertEqual(dispatcher.boardSize, 4)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(dispatcher.boardSize, 5)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)

        dispatcher.dispatch(.selectBoardSize(.fourByFour))
        XCTAssertEqual(dispatcher.boardSize, 4)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
    }

    func testStartDailyChallengeActionUpdatesBoardSizeWhenSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)
        XCTAssertEqual(dispatcher.boardSize, 4)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive))
        XCTAssertEqual(dispatcher.boardSize, 5)
        XCTAssertEqual(dispatcher.boardSize, dispatcher.coordinator.boardSize)
    }
}
