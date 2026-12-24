import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardStatusTests: XCTestCase {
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

    func testPlayingStatusMatchesCoordinator() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
    }

    func testWonStatusMatchesCoordinator() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, score: 4096)

        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
        XCTAssertEqual(dispatcher.boardStatus, .won)
    }

    func testLostStatusMatchesCoordinator() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 512)

        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
        XCTAssertEqual(dispatcher.boardStatus, .lost)
    }

    func testMergeToWinAndUndoUpdateBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertEqual(dispatcher.boardStatus, .playing)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardStatus, .won)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
    }
}
