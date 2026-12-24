import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 17
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyVM, emptyScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScreen.boardAccessibilityDescription, emptyVM.boardAccessibilityDescription)
            XCTAssertTrue(emptyScreen.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(emptyScreen.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleVM, singleScreen) = makePair(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleScreen.boardAccessibilityDescription, singleVM.boardAccessibilityDescription)
            XCTAssertTrue(singleScreen.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(singleScreen.boardAccessibilityDescription.contains("highest tile 2"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullVM, fullScreen) = makePair(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScreen.boardAccessibilityDescription, fullVM.boardAccessibilityDescription)
            XCTAssertTrue(fullScreen.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(fullScreen.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells)
        let initialDescription = screen.boardAccessibilityDescription

        XCTAssertEqual(initialDescription, viewModel.boardAccessibilityDescription)
        XCTAssertTrue(initialDescription.contains("25% full"))
        XCTAssertTrue(initialDescription.contains("merge available"))

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardAccessibilityDescription, initialDescription)
        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)
        XCTAssertTrue(screen.boardAccessibilityDescription.contains("4 by 4 board"))
    }
}
#endif
