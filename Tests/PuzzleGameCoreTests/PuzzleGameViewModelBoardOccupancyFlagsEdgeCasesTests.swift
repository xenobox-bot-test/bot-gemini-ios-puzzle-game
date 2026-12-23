import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyViewModel = makeViewModel(cells: emptyCells, size: size)
            XCTAssertTrue(emptyViewModel.isBoardEmpty)
            XCTAssertFalse(emptyViewModel.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleViewModel = makeViewModel(cells: singleCells, size: size)
            XCTAssertFalse(singleViewModel.isBoardEmpty)
            XCTAssertFalse(singleViewModel.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullViewModel = makeViewModel(cells: fullCells, size: size)
            XCTAssertFalse(fullViewModel.isBoardEmpty)
            XCTAssertTrue(fullViewModel.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 100)

        XCTAssertFalse(viewModel.isBoardEmpty)
        XCTAssertFalse(viewModel.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let viewModel = makeViewModel(cells: cells, seed: 13)
        XCTAssertTrue(viewModel.isBoardFull)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.isBoardFull, viewModel.rootState.isBoardFull)
        XCTAssertEqual(viewModel.isBoardEmpty, viewModel.rootState.isBoardEmpty)

        viewModel.send(.undo)
        XCTAssertTrue(viewModel.isBoardFull)
        XCTAssertFalse(viewModel.isBoardEmpty)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.isBoardFull, viewModel.rootState.isBoardFull)
        XCTAssertEqual(viewModel.isBoardEmpty, viewModel.rootState.isBoardEmpty)
    }
}
#endif
