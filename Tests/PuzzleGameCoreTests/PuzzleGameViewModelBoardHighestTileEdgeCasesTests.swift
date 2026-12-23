import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyViewModel = makeViewModel(cells: emptyCells, size: size)
            XCTAssertEqual(emptyViewModel.boardHighestTile, 0)
            XCTAssertEqual(emptyViewModel.boardHighestTile, emptyViewModel.rootState.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleViewModel = makeViewModel(cells: singleCells, size: size)
            XCTAssertEqual(singleViewModel.boardHighestTile, 2)
            XCTAssertEqual(singleViewModel.boardHighestTile, singleViewModel.rootState.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let duplicateMaxViewModel = makeViewModel(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxViewModel.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxViewModel.boardHighestTile, duplicateMaxViewModel.rootState.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(viewModel.boardHighestTile, 8)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardHighestTile, 16)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardHighestTile, 8)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)
        XCTAssertGreaterThan(viewModel.boardHighestTile, 0)
    }
}
#endif
