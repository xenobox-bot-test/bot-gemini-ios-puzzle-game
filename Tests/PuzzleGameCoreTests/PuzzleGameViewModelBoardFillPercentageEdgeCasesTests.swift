import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardFillPercentageEdgeCasesTests: XCTestCase {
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
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeViewModel(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardFillPercentage, 0)
            XCTAssertEqual(empty.boardFillPercentage, empty.rootState.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeViewModel(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardFillPercentage, expectedSingle)
            XCTAssertEqual(single.boardFillPercentage, single.rootState.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeViewModel(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardFillPercentage, 100)
            XCTAssertEqual(full.boardFillPercentage, full.rootState.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells)

        XCTAssertEqual(viewModel.boardFillPercentage, 25)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(viewModel.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(viewModel.boardFillPercentage, 100)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardFillPercentage, 25)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
        XCTAssertGreaterThan(viewModel.boardFillPercentage, 0)
    }
}
#endif
