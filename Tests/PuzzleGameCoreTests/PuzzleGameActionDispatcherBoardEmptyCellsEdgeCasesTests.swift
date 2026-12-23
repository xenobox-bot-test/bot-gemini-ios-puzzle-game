import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardEmptyCellsEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyDispatcher = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(emptyDispatcher.boardEmptyCells, total)
            XCTAssertEqual(emptyDispatcher.boardEmptyCells, emptyDispatcher.coordinator.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleDispatcher = makeDispatcher(cells: singleCells, size: size)
            XCTAssertEqual(singleDispatcher.boardEmptyCells, total - 1)
            XCTAssertEqual(singleDispatcher.boardEmptyCells, singleDispatcher.coordinator.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullDispatcher = makeDispatcher(cells: fullCells, size: size)
            XCTAssertEqual(fullDispatcher.boardEmptyCells, 0)
            XCTAssertEqual(fullDispatcher.boardEmptyCells, fullDispatcher.coordinator.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, score: 100)

        XCTAssertEqual(dispatcher.boardEmptyCells, 1)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.coordinator.boardEmptyCells)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.currentRootState.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let dispatcher = makeDispatcher(cells: cells, seed: 13)
        XCTAssertEqual(dispatcher.boardEmptyCells, 0)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.coordinator.boardEmptyCells)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.currentRootState.boardEmptyCells)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardEmptyCells, 0)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.coordinator.boardEmptyCells)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.coordinator.boardEmptyCells)
        XCTAssertEqual(dispatcher.boardEmptyCells, dispatcher.currentRootState.boardEmptyCells)
    }
}
