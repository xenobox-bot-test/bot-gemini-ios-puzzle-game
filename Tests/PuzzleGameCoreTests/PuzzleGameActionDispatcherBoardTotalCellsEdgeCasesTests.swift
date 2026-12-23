import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardTotalCellsEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyDispatcher.boardTotalCells, total)
            XCTAssertEqual(emptyDispatcher.boardTotalCells, emptyDispatcher.coordinator.boardTotalCells)
            XCTAssertEqual(emptyDispatcher.boardOccupiedCells + emptyDispatcher.boardEmptyCells, emptyDispatcher.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleDispatcher = makeDispatcher(cells: singleCells, size: size)
            XCTAssertEqual(singleDispatcher.boardTotalCells, total)
            XCTAssertEqual(singleDispatcher.boardOccupiedCells + singleDispatcher.boardEmptyCells, singleDispatcher.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullDispatcher = makeDispatcher(cells: fullCells, size: size)
            XCTAssertEqual(fullDispatcher.boardTotalCells, total)
            XCTAssertEqual(fullDispatcher.boardOccupiedCells + fullDispatcher.boardEmptyCells, fullDispatcher.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(dispatcher.boardTotalCells, 16)
        XCTAssertEqual(dispatcher.boardOccupiedCells + dispatcher.boardEmptyCells, dispatcher.boardTotalCells)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardTotalCells, 16)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.coordinator.boardTotalCells)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.currentRootState.boardTotalCells)
        XCTAssertEqual(dispatcher.boardOccupiedCells + dispatcher.boardEmptyCells, dispatcher.boardTotalCells)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardTotalCells, 16)
        XCTAssertEqual(dispatcher.boardOccupiedCells + dispatcher.boardEmptyCells, dispatcher.boardTotalCells)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardTotalCells, 16)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.coordinator.boardTotalCells)
        XCTAssertEqual(dispatcher.boardTotalCells, dispatcher.currentRootState.boardTotalCells)
        XCTAssertEqual(dispatcher.boardOccupiedCells + dispatcher.boardEmptyCells, dispatcher.boardTotalCells)
    }
}
