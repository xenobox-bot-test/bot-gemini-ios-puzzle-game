import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (_, emptyScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertTrue(emptyScreen.isBoardEmpty)
            XCTAssertFalse(emptyScreen.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (_, singleScreen) = makePair(cells: singleCells, size: size)
            XCTAssertFalse(singleScreen.isBoardEmpty)
            XCTAssertFalse(singleScreen.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (_, fullScreen) = makePair(cells: fullCells, size: size)
            XCTAssertFalse(fullScreen.isBoardEmpty)
            XCTAssertTrue(fullScreen.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let (_, screen) = makePair(cells: cells, score: 100)

        XCTAssertFalse(screen.isBoardEmpty)
        XCTAssertFalse(screen.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (viewModel, screen) = makePair(cells: cells, seed: 13)
        XCTAssertTrue(screen.isBoardFull)
        XCTAssertFalse(screen.isBoardEmpty)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.isBoardFull, viewModel.rootState.isBoardFull)
        XCTAssertEqual(screen.isBoardEmpty, viewModel.rootState.isBoardEmpty)

        viewModel.send(.undo)
        XCTAssertTrue(screen.isBoardFull)
        XCTAssertFalse(screen.isBoardEmpty)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.isBoardFull, viewModel.rootState.isBoardFull)
        XCTAssertEqual(screen.isBoardEmpty, viewModel.rootState.isBoardEmpty)
    }
}
#endif
