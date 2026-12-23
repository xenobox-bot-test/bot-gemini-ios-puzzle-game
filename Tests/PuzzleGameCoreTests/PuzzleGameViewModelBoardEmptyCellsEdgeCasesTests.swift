import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardEmptyCellsEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyViewModel.boardEmptyCells, total)
            XCTAssertEqual(emptyViewModel.boardEmptyCells, emptyViewModel.rootState.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleViewModel = makeViewModel(cells: singleCells, size: size)
            XCTAssertEqual(singleViewModel.boardEmptyCells, total - 1)
            XCTAssertEqual(singleViewModel.boardEmptyCells, singleViewModel.rootState.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullViewModel = makeViewModel(cells: fullCells, size: size)
            XCTAssertEqual(fullViewModel.boardEmptyCells, 0)
            XCTAssertEqual(fullViewModel.boardEmptyCells, fullViewModel.rootState.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 100)

        XCTAssertEqual(viewModel.boardEmptyCells, 1)
        XCTAssertEqual(viewModel.boardEmptyCells, viewModel.rootState.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let viewModel = makeViewModel(cells: cells, seed: 13)
        XCTAssertEqual(viewModel.boardEmptyCells, 0)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardEmptyCells, viewModel.rootState.boardEmptyCells)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardEmptyCells, 0)
        XCTAssertEqual(viewModel.boardEmptyCells, viewModel.rootState.boardEmptyCells)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardEmptyCells, viewModel.rootState.boardEmptyCells)
    }
}
#endif
