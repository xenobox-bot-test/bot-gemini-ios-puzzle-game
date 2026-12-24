import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(empty.boardAccessibilityDescription, empty.coordinator.boardAccessibilityDescription)
            XCTAssertTrue(empty.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(empty.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeDispatcher(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardAccessibilityDescription, single.coordinator.boardAccessibilityDescription)
            XCTAssertTrue(single.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(single.boardAccessibilityDescription.contains("highest tile 2"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeDispatcher(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardAccessibilityDescription, full.coordinator.boardAccessibilityDescription)
            XCTAssertTrue(full.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(full.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let dispatcher = makeDispatcher(cells: cells)
        let initialDescription = dispatcher.boardAccessibilityDescription

        XCTAssertEqual(initialDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertTrue(initialDescription.contains("25% full"))
        XCTAssertTrue(initialDescription.contains("merge available"))

        dispatcher.dispatch(.move(.left))
        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)

        dispatcher.dispatch(.undo)
        XCTAssertEqual(dispatcher.boardAccessibilityDescription, initialDescription)
        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)

        dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertTrue(dispatcher.boardAccessibilityDescription.contains("4 by 4 board"))
    }
}
