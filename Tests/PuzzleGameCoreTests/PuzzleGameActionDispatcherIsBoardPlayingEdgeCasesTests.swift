import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardPlayingEdgeCasesTests: XCTestCase {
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
            XCTAssertTrue(playing.isBoardPlaying)
            XCTAssertEqual(playing.isBoardPlaying, playing.coordinator.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeDispatcher(cells: wonCells, size: size, score: 4096)
            XCTAssertFalse(won.isBoardPlaying)
            XCTAssertEqual(won.isBoardPlaying, won.coordinator.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeDispatcher(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardPlaying)
            XCTAssertEqual(lost.isBoardPlaying, lost.coordinator.isBoardPlaying)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 0)
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)

        dispatcher.dispatch(.move(.left))
        XCTAssertFalse(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)

        dispatcher.dispatch(.undo)
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)

        dispatcher.dispatch(.move(.left))
        XCTAssertFalse(dispatcher.isBoardPlaying)
        dispatcher.dispatch(.startNewGame)
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertFalse(dispatcher.isBoardPlaying)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertTrue(dispatcher.isBoardPlaying)
        XCTAssertEqual(dispatcher.isBoardPlaying, dispatcher.coordinator.isBoardPlaying)
    }
}
