import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardTotalCellsEdgeCasesTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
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
            let (emptyViewModel, emptyScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScreen.boardTotalCells, total)
            XCTAssertEqual(emptyScreen.boardTotalCells, emptyViewModel.boardTotalCells)
            XCTAssertEqual(emptyScreen.boardOccupiedCells + emptyScreen.boardEmptyCells, emptyScreen.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleViewModel, singleScreen) = makePair(cells: singleCells, size: size)
            XCTAssertEqual(singleScreen.boardTotalCells, total)
            XCTAssertEqual(singleScreen.boardTotalCells, singleViewModel.boardTotalCells)
            XCTAssertEqual(singleScreen.boardOccupiedCells + singleScreen.boardEmptyCells, singleScreen.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullViewModel, fullScreen) = makePair(cells: fullCells, size: size)
            XCTAssertEqual(fullScreen.boardTotalCells, total)
            XCTAssertEqual(fullScreen.boardTotalCells, fullViewModel.boardTotalCells)
            XCTAssertEqual(fullScreen.boardOccupiedCells + fullScreen.boardEmptyCells, fullScreen.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsSynchronizationAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(screen.boardTotalCells, 16)
        XCTAssertEqual(screen.boardOccupiedCells + screen.boardEmptyCells, screen.boardTotalCells)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardTotalCells, 16)
        XCTAssertEqual(screen.boardTotalCells, viewModel.boardTotalCells)
        XCTAssertEqual(screen.boardTotalCells, viewModel.rootState.boardTotalCells)
        XCTAssertEqual(screen.boardOccupiedCells + screen.boardEmptyCells, screen.boardTotalCells)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardTotalCells, 16)
        XCTAssertEqual(screen.boardTotalCells, viewModel.boardTotalCells)
        XCTAssertEqual(screen.boardOccupiedCells + screen.boardEmptyCells, screen.boardTotalCells)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardTotalCells, 16)
        XCTAssertEqual(screen.boardTotalCells, viewModel.boardTotalCells)
        XCTAssertEqual(screen.boardTotalCells, viewModel.rootState.boardTotalCells)
        XCTAssertEqual(screen.boardOccupiedCells + screen.boardEmptyCells, screen.boardTotalCells)
    }
}
#endif
