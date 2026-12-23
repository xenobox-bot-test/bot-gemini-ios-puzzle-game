import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyDispatcher = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertTrue(emptyDispatcher.isBoardEmpty)
            XCTAssertFalse(emptyDispatcher.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleDispatcher = makeDispatcher(cells: singleCells, size: size)
            XCTAssertFalse(singleDispatcher.isBoardEmpty)
            XCTAssertFalse(singleDispatcher.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullDispatcher = makeDispatcher(cells: fullCells, size: size)
            XCTAssertFalse(fullDispatcher.isBoardEmpty)
            XCTAssertTrue(fullDispatcher.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 100)

        XCTAssertFalse(dispatcher.isBoardEmpty)
        XCTAssertFalse(dispatcher.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let dispatcher = makeDispatcher(cells: cells, seed: 13)
        XCTAssertTrue(dispatcher.isBoardFull)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.isBoardFull, dispatcher.currentRootState.isBoardFull)
        XCTAssertEqual(dispatcher.isBoardEmpty, dispatcher.currentRootState.isBoardEmpty)

        dispatcher.dispatch(.undo)
        XCTAssertTrue(dispatcher.isBoardFull)
        XCTAssertFalse(dispatcher.isBoardEmpty)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.isBoardFull, dispatcher.currentRootState.isBoardFull)
        XCTAssertEqual(dispatcher.isBoardEmpty, dispatcher.currentRootState.isBoardEmpty)
    }
}
