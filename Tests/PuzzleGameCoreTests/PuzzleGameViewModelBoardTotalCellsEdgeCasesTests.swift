import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardTotalCellsEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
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
            let emptyViewModel = makeViewModel(cells: emptyCells, size: size)
            XCTAssertEqual(emptyViewModel.boardTotalCells, total)
            XCTAssertEqual(emptyViewModel.boardTotalCells, emptyViewModel.rootState.boardTotalCells)
            XCTAssertEqual(emptyViewModel.boardOccupiedCells + emptyViewModel.boardEmptyCells, emptyViewModel.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleViewModel = makeViewModel(cells: singleCells, size: size)
            XCTAssertEqual(singleViewModel.boardTotalCells, total)
            XCTAssertEqual(singleViewModel.boardOccupiedCells + singleViewModel.boardEmptyCells, singleViewModel.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullViewModel = makeViewModel(cells: fullCells, size: size)
            XCTAssertEqual(fullViewModel.boardTotalCells, total)
            XCTAssertEqual(fullViewModel.boardOccupiedCells + fullViewModel.boardEmptyCells, fullViewModel.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let viewModel = makeViewModel(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(viewModel.boardTotalCells, 16)
        XCTAssertEqual(viewModel.boardOccupiedCells + viewModel.boardEmptyCells, viewModel.boardTotalCells)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardTotalCells, 16)
        XCTAssertEqual(viewModel.boardTotalCells, viewModel.rootState.boardTotalCells)
        XCTAssertEqual(viewModel.boardOccupiedCells + viewModel.boardEmptyCells, viewModel.boardTotalCells)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardTotalCells, 16)
        XCTAssertEqual(viewModel.boardOccupiedCells + viewModel.boardEmptyCells, viewModel.boardTotalCells)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardTotalCells, 16)
        XCTAssertEqual(viewModel.boardTotalCells, viewModel.rootState.boardTotalCells)
        XCTAssertEqual(viewModel.boardOccupiedCells + viewModel.boardEmptyCells, viewModel.boardTotalCells)
    }
}
#endif
