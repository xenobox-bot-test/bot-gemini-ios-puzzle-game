import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardFillPercentageEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyScreen.boardFillPercentage, 0)
            XCTAssertEqual(emptyScreen.boardFillPercentage, emptyVM.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleVM, singleScreen) = makePair(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleScreen.boardFillPercentage, expectedSingle)
            XCTAssertEqual(singleScreen.boardFillPercentage, singleVM.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullVM, fullScreen) = makePair(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScreen.boardFillPercentage, 100)
            XCTAssertEqual(fullScreen.boardFillPercentage, fullVM.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells)

        XCTAssertEqual(screen.boardFillPercentage, 25)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(screen.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(screen.boardFillPercentage, 100)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardFillPercentage, 25)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
        XCTAssertGreaterThan(screen.boardFillPercentage, 0)
    }
}
#endif
