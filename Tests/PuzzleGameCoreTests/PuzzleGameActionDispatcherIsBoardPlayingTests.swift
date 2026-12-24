import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardPlayingTests: XCTestCase {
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

    func testPlayingBoardReportsTrue() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, score: 4096)

        XCTAssertFalse(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 512)

        XCTAssertFalse(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }

    func testMergeToWinAndUndoUpdateIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertTrue(dispatcher.isBoardPlaying)

        dispatcher.dispatch(.move(.left))
        XCTAssertFalse(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)

        dispatcher.dispatch(.undo)
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }
}
