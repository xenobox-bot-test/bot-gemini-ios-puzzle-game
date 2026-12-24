import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardStatusEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.coordinator.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeDispatcher(cells: wonCells, size: size, score: 4096)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.coordinator.boardStatus)

            var lostCells = emptyCells
            for row in 0..<n {
                for col in 0..<n {
                    lostCells[row][col] = (row + col).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeDispatcher(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.coordinator.boardStatus)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardStatus, .won)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardStatus, .won)
        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStatusToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertEqual(dispatcher.boardStatus, .won)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertEqual(dispatcher.boardStatus, dispatcher.coordinator.boardStatus)
    }
}
