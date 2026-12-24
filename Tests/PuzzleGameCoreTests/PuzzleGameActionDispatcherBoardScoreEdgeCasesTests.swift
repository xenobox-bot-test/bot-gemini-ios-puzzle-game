import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardScoreEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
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

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zero = makeDispatcher(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zero.boardScore, 0)
            XCTAssertEqual(zero.boardScore, zero.coordinator.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scored = makeDispatcher(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scored.boardScore, 2048)
            XCTAssertEqual(scored.boardScore, scored.coordinator.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        let initialScore = dispatcher.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(initialScore, dispatcher.coordinator.boardScore)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardScore, 16)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardScore, initialScore)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardScore, 0)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
    }

    func testSelectBoardSizeAndDailyChallengeResetBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(dispatcher.boardScore, 512)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(dispatcher.boardScore, 0)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertEqual(dispatcher.boardScore, 0)
        XCTAssertEqual(dispatcher.boardScore, dispatcher.coordinator.boardScore)
    }
}
