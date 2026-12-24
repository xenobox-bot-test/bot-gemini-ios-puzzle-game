import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherIsBoardLostEdgeCasesTests: XCTestCase {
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
            XCTAssertFalse(playing.isBoardLost)
            XCTAssertEqual(playing.isBoardLost, playing.coordinator.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeDispatcher(cells: wonCells, size: size, score: 4096)
            XCTAssertFalse(won.isBoardLost)
            XCTAssertEqual(won.isBoardLost, won.coordinator.isBoardLost)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeDispatcher(cells: lostCells, size: size, score: 512)
            XCTAssertTrue(lost.isBoardLost)
            XCTAssertEqual(lost.isBoardLost, lost.coordinator.isBoardLost)
        }
    }

    func testFullMergeableBoardRemainsNotLost() {
        let cells = [
            [2, 2, 4, 8],
            [16, 32, 64, 128],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 256)

        XCTAssertTrue(dispatcher.isBoardFull)
        XCTAssertTrue(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardStatus, .playing)
        XCTAssertFalse(dispatcher.isBoardLost)
    }

    func testSelectBoardSizeAndDailyChallengeResetLostStateToNotLost() {
        let lostCells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let dispatcher = makeDispatcher(cells: lostCells, size: .fourByFour, score: 512)
        XCTAssertTrue(dispatcher.isBoardLost)

        dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)

        dispatcher.dispatch(.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil))
        XCTAssertFalse(dispatcher.isBoardLost)
        XCTAssertEqual(dispatcher.isBoardLost, dispatcher.coordinator.isBoardLost)
    }
}
