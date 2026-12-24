import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardLostTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testPlayingBoardReportsFalse() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertFalse(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, score: 4096)

        XCTAssertFalse(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 512)

        XCTAssertTrue(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)
    }

    func testLostBoardStartNewGameUpdatesIsBoardLost() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 512)
        XCTAssertTrue(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)

        dispatcher.dispatch(.startNewGame)
        XCTAssertFalse(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)
    }
}
