import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardFillPercentageEdgeCasesTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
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
            let empty = makeDispatcher(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardFillPercentage, 0)
            XCTAssertEqual(empty.boardFillPercentage, empty.coordinator.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeDispatcher(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardFillPercentage, expectedSingle)
            XCTAssertEqual(single.boardFillPercentage, single.coordinator.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeDispatcher(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardFillPercentage, 100)
            XCTAssertEqual(full.boardFillPercentage, full.coordinator.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells)

        XCTAssertEqual(dispatcher.boardFillPercentage, 25)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(dispatcher.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(dispatcher.boardFillPercentage, 100)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardFillPercentage, 25)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardFillPercentage, dispatcher.coordinator.boardFillPercentage)
        XCTAssertGreaterThan(dispatcher.boardFillPercentage, 0)
    }
}
