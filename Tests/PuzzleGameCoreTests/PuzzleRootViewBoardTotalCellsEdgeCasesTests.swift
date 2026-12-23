import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardTotalCellsEdgeCasesTests: XCTestCase {
    private func makeRootView(state: PuzzleRootState) -> PuzzleRootView {
        PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return makeRootView(state: state)
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardTotalCells, total)
            XCTAssertEqual(emptyView.boardTotalCells, emptyView.state.boardTotalCells)
            XCTAssertEqual(emptyView.boardOccupiedCells + emptyView.boardEmptyCells, emptyView.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardTotalCells, total)
            XCTAssertEqual(singleView.boardTotalCells, singleView.state.boardTotalCells)
            XCTAssertEqual(singleView.boardOccupiedCells + singleView.boardEmptyCells, singleView.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells)
            XCTAssertEqual(fullView.boardTotalCells, total)
            XCTAssertEqual(fullView.boardTotalCells, fullView.state.boardTotalCells)
            XCTAssertEqual(fullView.boardOccupiedCells + fullView.boardEmptyCells, fullView.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsSynchronizationAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initialView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(initialView.boardTotalCells, 16)
        XCTAssertEqual(initialView.boardOccupiedCells + initialView.boardEmptyCells, initialView.boardTotalCells)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardTotalCells, 16)
        XCTAssertEqual(afterMoveView.boardTotalCells, coordinator.currentRootState.boardTotalCells)
        XCTAssertEqual(afterMoveView.boardOccupiedCells + afterMoveView.boardEmptyCells, afterMoveView.boardTotalCells)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterUndoView.boardTotalCells, 16)
        XCTAssertEqual(afterUndoView.boardTotalCells, coordinator.currentRootState.boardTotalCells)
        XCTAssertEqual(afterUndoView.boardOccupiedCells + afterUndoView.boardEmptyCells, afterUndoView.boardTotalCells)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(newGameView.boardTotalCells, 16)
        XCTAssertEqual(newGameView.boardTotalCells, coordinator.currentRootState.boardTotalCells)
        XCTAssertEqual(newGameView.boardOccupiedCells + newGameView.boardEmptyCells, newGameView.boardTotalCells)
    }
}
#endif
