import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardEmptyCellsEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyScreen.boardEmptyCells, total)
            XCTAssertEqual(emptyScreen.boardEmptyCells, emptyViewModel.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleViewModel, singleScreen) = makePair(cells: singleCells, size: size)
            XCTAssertEqual(singleScreen.boardEmptyCells, total - 1)
            XCTAssertEqual(singleScreen.boardEmptyCells, singleViewModel.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullViewModel, fullScreen) = makePair(cells: fullCells, size: size)
            XCTAssertEqual(fullScreen.boardEmptyCells, 0)
            XCTAssertEqual(fullScreen.boardEmptyCells, fullViewModel.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 100)

        XCTAssertEqual(screen.boardEmptyCells, 1)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.boardEmptyCells)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.rootState.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (viewModel, screen) = makePair(cells: cells, seed: 13)
        XCTAssertEqual(screen.boardEmptyCells, 0)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardEmptyCells, viewModel.boardEmptyCells)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.rootState.boardEmptyCells)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardEmptyCells, 0)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.boardEmptyCells)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.boardEmptyCells)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.rootState.boardEmptyCells)
    }
}
#endif
