import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardSizeEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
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
            let empty = makeViewModel(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardSize, n)
            XCTAssertEqual(empty.boardSize, empty.rootState.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeViewModel(cells: singleCells, size: size)
            XCTAssertEqual(single.boardSize, n)
            XCTAssertEqual(single.boardSize, single.rootState.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeViewModel(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardSize, n)
            XCTAssertEqual(full.boardSize, full.rootState.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells)
        let initialSize = viewModel.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(initialSize, viewModel.rootState.boardSize)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardSize, 4)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardSize, initialSize)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardSize, 4)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
    }

    func testSelectBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells, size: .fourByFour)
        XCTAssertEqual(viewModel.boardSize, 4)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.boardSize, 5)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(viewModel.boardSize, 5)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(viewModel.boardSize, 4)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
    }
}
#endif
