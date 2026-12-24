import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardWonEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertFalse(playing.isBoardWon)
            XCTAssertEqual(playing.isBoardWon, playing.coordinator.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeDispatcher(cells: wonCells, size: size, score: 4096)
            XCTAssertTrue(won.isBoardWon)
            XCTAssertEqual(won.isBoardWon, won.coordinator.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeDispatcher(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardWon)
            XCTAssertEqual(lost.isBoardWon, lost.coordinator.isBoardWon)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)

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

    func testSelectBoardSizeAndDailyChallengeResetWonStateToNotWon() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertTrue(dispatcher.isBoardWon)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertFalse(dispatcher.isBoardWon)
        XCTAssertEqual(dispatcher.isBoardWon, dispatcher.coordinator.isBoardWon)
    }
}
