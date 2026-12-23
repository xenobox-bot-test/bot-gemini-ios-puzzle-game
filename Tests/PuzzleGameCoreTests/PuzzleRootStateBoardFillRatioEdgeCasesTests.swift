import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardFillRatioEdgeCasesTests: XCTestCase {
    private func makeRootState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = Double(n * n)
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyState = makeRootState(cells: emptyCells)
            XCTAssertEqual(emptyState.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleState = makeRootState(cells: singleCells)
            XCTAssertEqual(singleState.boardFillRatio, 1.0 / total, accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullState = makeRootState(cells: fullCells)
            XCTAssertEqual(fullState.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingMatchesExpectedRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let state = makeRootState(cells: cells, score: 100)

        XCTAssertEqual(state.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(state.boardFillRatio, state.boardSummary.fillRatio, accuracy: 0.0001)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveUndoAndStartNewGameKeepBoardFillRatioSynchronized() {
        let store = InMemoryGameStateStore()
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 13)
            )
        )

        XCTAssertEqual(viewModel.rootState.boardFillRatio, 1.0, accuracy: 0.0001)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.rootState.boardFillRatio, viewModel.rootState.boardSummary.fillRatio, accuracy: 0.0001)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.rootState.boardFillRatio, 1.0, accuracy: 0.0001)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.rootState.boardFillRatio, viewModel.rootState.boardSummary.fillRatio, accuracy: 0.0001)
    }
    #endif
}
