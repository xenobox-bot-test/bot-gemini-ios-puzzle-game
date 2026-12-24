import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardSizeEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyVM, emptyScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScreen.boardSize, n)
            XCTAssertEqual(emptyScreen.boardSize, emptyVM.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleVM, singleScreen) = makePair(cells: singleCells, size: size)
            XCTAssertEqual(singleScreen.boardSize, n)
            XCTAssertEqual(singleScreen.boardSize, singleVM.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullVM, fullScreen) = makePair(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScreen.boardSize, n)
            XCTAssertEqual(fullScreen.boardSize, fullVM.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells)
        let initialSize = screen.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(initialSize, viewModel.boardSize)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardSize, 4)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardSize, initialSize)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardSize, 4)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
    }

    func testSelectBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour)
        XCTAssertEqual(screen.boardSize, 4)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(screen.boardSize, 5)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(screen.boardSize, 5)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(screen.boardSize, 4)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
    }
}
#endif
