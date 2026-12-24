import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyViewModel, emptyScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScreen.boardHighestTile, 0)
            XCTAssertEqual(emptyScreen.boardHighestTile, emptyViewModel.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleViewModel, singleScreen) = makePair(cells: singleCells, size: size)
            XCTAssertEqual(singleScreen.boardHighestTile, 2)
            XCTAssertEqual(singleScreen.boardHighestTile, singleViewModel.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let (duplicateMaxViewModel, duplicateMaxScreen) = makePair(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxScreen.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxScreen.boardHighestTile, duplicateMaxViewModel.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(screen.boardHighestTile, 8)
        XCTAssertEqual(screen.boardHighestTile, viewModel.boardHighestTile)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardHighestTile, 16)
        XCTAssertEqual(screen.boardHighestTile, viewModel.boardHighestTile)
        XCTAssertEqual(screen.boardHighestTile, viewModel.rootState.boardHighestTile)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardHighestTile, 8)
        XCTAssertEqual(screen.boardHighestTile, viewModel.boardHighestTile)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardHighestTile, viewModel.boardHighestTile)
        XCTAssertEqual(screen.boardHighestTile, viewModel.rootState.boardHighestTile)
        XCTAssertGreaterThan(screen.boardHighestTile, 0)
    }
}
#endif
