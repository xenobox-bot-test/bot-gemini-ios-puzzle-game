import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardWonTests: XCTestCase {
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

        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, score: 4096)

        XCTAssertTrue(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 512)

        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)
    }

    func testMergeToWinUndoAndStartNewGameUpdateIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertFalse(dispatcher.isBoardWon)

        dispatcher.dispatch(.move(.left))
        XCTAssertTrue(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)

        dispatcher.dispatch(.undo)
        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)

        dispatcher.dispatch(.move(.left))
        XCTAssertTrue(dispatcher.isBoardWon)
        dispatcher.dispatch(.startNewGame)
        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)
    }
}
