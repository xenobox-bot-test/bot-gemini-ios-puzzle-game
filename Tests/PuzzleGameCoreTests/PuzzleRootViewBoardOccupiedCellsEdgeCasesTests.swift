import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardOccupiedCellsEdgeCasesTests: XCTestCase {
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
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardOccupiedCells, 0)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardOccupiedCells, 1)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells)
            XCTAssertEqual(fullView.boardOccupiedCells, total)
        }
    }

    func testSingleEmptyCellRemainingReportsTotalMinusOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let view = makeRootView(cells: cells, score: 100)

        XCTAssertEqual(view.boardOccupiedCells, 15)
    }

    func testMoveUndoAndStartNewGameKeepBoardOccupiedCellsSynchronized() {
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
        XCTAssertEqual(initialView.boardOccupiedCells, 16)

        viewModel.send(.move(.left))
        let movedView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(movedView.boardOccupiedCells, viewModel.rootState.boardOccupiedCells)

        viewModel.send(.undo)
        let undoneView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(undoneView.boardOccupiedCells, 16)

        viewModel.send(.startNewGame)
        let resetView = makeRootView(state: viewModel.rootState)
        XCTAssertEqual(resetView.boardOccupiedCells, viewModel.rootState.boardOccupiedCells)
    }
}
#endif
