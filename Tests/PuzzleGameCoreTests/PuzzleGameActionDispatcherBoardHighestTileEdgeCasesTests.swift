import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyDispatcher = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(emptyDispatcher.boardHighestTile, 0)
            XCTAssertEqual(emptyDispatcher.boardHighestTile, emptyDispatcher.coordinator.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleDispatcher = makeDispatcher(cells: singleCells, size: size)
            XCTAssertEqual(singleDispatcher.boardHighestTile, 2)
            XCTAssertEqual(singleDispatcher.boardHighestTile, singleDispatcher.coordinator.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let duplicateMaxDispatcher = makeDispatcher(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxDispatcher.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxDispatcher.boardHighestTile, duplicateMaxDispatcher.coordinator.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(dispatcher.boardHighestTile, 8)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardHighestTile, 16)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardHighestTile, 8)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardHighestTile, dispatcher.coordinator.boardHighestTile)
        XCTAssertGreaterThan(dispatcher.boardHighestTile, 0)
    }
}
