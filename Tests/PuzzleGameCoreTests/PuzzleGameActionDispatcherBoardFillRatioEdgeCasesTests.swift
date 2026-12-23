import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardFillRatioEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        return PuzzleGameActionDispatcher(coordinator: coordinator)
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = Double(n * n)
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyDispatcher = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(emptyDispatcher.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleDispatcher = makeDispatcher(cells: singleCells, size: size)
            XCTAssertEqual(singleDispatcher.boardFillRatio, 1.0 / total, accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullDispatcher = makeDispatcher(cells: fullCells, size: size)
            XCTAssertEqual(fullDispatcher.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingMatchesExpectedRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 100)

        XCTAssertEqual(dispatcher.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(dispatcher.boardFillRatio, dispatcher.currentRootState.boardFillRatio, accuracy: 0.0001)
    }

    func testMoveUndoAndStartNewGameKeepBoardFillRatioSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let dispatcher = makeDispatcher(cells: cells, seed: 13)
        XCTAssertEqual(dispatcher.boardFillRatio, 1.0, accuracy: 0.0001)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardFillRatio, dispatcher.currentRootState.boardFillRatio, accuracy: 0.0001)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardFillRatio, 1.0, accuracy: 0.0001)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardFillRatio, dispatcher.currentRootState.boardFillRatio, accuracy: 0.0001)
    }
}
