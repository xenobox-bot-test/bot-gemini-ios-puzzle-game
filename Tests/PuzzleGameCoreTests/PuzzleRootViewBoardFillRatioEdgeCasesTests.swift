import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardFillRatioEdgeCasesTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    private func makeRootView(state: PuzzleRootState) -> PuzzleRootView {
        PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardFillRatio, 1.0 / Double(n * n), accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells)
            XCTAssertEqual(fullView.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingReportsExactFillRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let view = makeRootView(cells: cells, score: 100)

        XCTAssertEqual(view.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
    }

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

        let initialView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(initialView.boardFillRatio, 1.0, accuracy: 0.0001)

        viewModel.send(.move(.left))
        let movedView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(movedView.boardFillRatio, viewModel.rootState.boardFillRatio, accuracy: 0.0001)

        viewModel.send(.undo)
        let undoneView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(undoneView.boardFillRatio, 1.0, accuracy: 0.0001)

        viewModel.send(.startNewGame)
        let resetView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(resetView.boardFillRatio, viewModel.rootState.boardFillRatio, accuracy: 0.0001)
    }
}
#endif
