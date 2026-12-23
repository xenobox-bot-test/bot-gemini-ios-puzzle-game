import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        return PuzzleGameActionDispatcher(coordinator: coordinator)
    }

    func testTiedDirectionsAndMultiRowMergeScoresOnDispatcher() {
        let tiedBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let tiedDispatcher = makeDispatcher(board: tiedBoard)
        XCTAssertEqual(tiedDispatcher.mergeScore(for: .left), 8)
        XCTAssertEqual(tiedDispatcher.mergeScore(for: .right), 8)
        XCTAssertEqual(tiedDispatcher.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedDispatcher.hasMergeableSuggestedMove)

        let multiRowBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let multiDispatcher = makeDispatcher(board: multiRowBoard)
        XCTAssertEqual(multiDispatcher.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiDispatcher.hasMergeableSuggestedMove)
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreOnDispatcher() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let dispatcher = makeDispatcher(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(dispatcher.suggestedMoveMergeScore, 4)
            XCTAssertTrue(dispatcher.hasMergeableSuggestedMove)
        }
    }

    func testDismissBannerDoesNotChangeSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let dispatcher = makeDispatcher(board: board)

        dispatcher.dispatch(.dismissBanner(.dailyChallenge))
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, 12)
        XCTAssertTrue(dispatcher.hasMergeableSuggestedMove)
    }

    func testStartNewGameKeepsDispatcherAndRootStateSynchronized() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let dispatcher = makeDispatcher(board: board, seed: 99)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.suggestedMoveMergeScore, dispatcher.currentRootState.suggestedMoveMergeScore)
        XCTAssertEqual(dispatcher.hasMergeableSuggestedMove, dispatcher.currentRootState.hasMergeableSuggestedMove)
    }
}
