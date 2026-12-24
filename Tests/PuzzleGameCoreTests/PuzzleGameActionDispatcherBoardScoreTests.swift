import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardScoreTests: XCTestCase {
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

    func testZeroScoreMatchesCoordinator() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let dispatcher = makeDispatcher(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
        XCTAssertEqual(dispatcher.boardScore, 0)
    }

    func testPositiveScoreMatchesCoordinator() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 128)

        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
        XCTAssertEqual(dispatcher.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesCoordinator() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
        XCTAssertEqual(dispatcher.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertEqual(dispatcher.boardScore, 0)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardScore, 16)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardScore, 0)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
    }
}
