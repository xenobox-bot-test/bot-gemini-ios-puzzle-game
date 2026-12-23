import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardEmptyCellsEdgeCasesTests: XCTestCase {
    private func makeRootView(session: GameSession) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: session)
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        makeRootView(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardEmptyCells, total)
            XCTAssertEqual(emptyView.boardEmptyCells, emptyView.state.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardEmptyCells, total - 1)
            XCTAssertEqual(singleView.boardEmptyCells, singleView.state.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells)
            XCTAssertEqual(fullView.boardEmptyCells, 0)
            XCTAssertEqual(fullView.boardEmptyCells, fullView.state.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let view = makeRootView(cells: cells, score: 100)

        XCTAssertEqual(view.boardEmptyCells, 1)
        XCTAssertEqual(view.boardEmptyCells, view.state.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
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

        let initialView = makeRootView(session: coordinator.session)
        XCTAssertEqual(initialView.boardEmptyCells, 0)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(session: coordinator.session)
        XCTAssertEqual(afterMoveView.boardEmptyCells, coordinator.currentRootState.boardEmptyCells)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(session: coordinator.session)
        XCTAssertEqual(afterUndoView.boardEmptyCells, 0)

        coordinator.startNewGame(size: .fourByFour)
        let newGameView = makeRootView(session: coordinator.session)
        XCTAssertEqual(newGameView.boardEmptyCells, coordinator.currentRootState.boardEmptyCells)
    }
}
#endif
