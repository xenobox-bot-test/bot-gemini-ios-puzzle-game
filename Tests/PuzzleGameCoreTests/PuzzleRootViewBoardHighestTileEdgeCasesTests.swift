import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleAndDuplicateMaxTileBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardHighestTile, 0)
            XCTAssertEqual(emptyView.boardHighestTile, emptyView.state.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardHighestTile, 2)
            XCTAssertEqual(singleView.boardHighestTile, singleView.state.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[0][1] = 64
            let duplicateMaxView = makeRootView(cells: duplicateMaxCells)
            XCTAssertEqual(duplicateMaxView.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxView.boardHighestTile, duplicateMaxView.state.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initialView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(initialView.boardHighestTile, 8)
        XCTAssertEqual(initialView.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardHighestTile, 16)
        XCTAssertEqual(afterMoveView.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterUndoView.boardHighestTile, 8)
        XCTAssertEqual(afterUndoView.boardHighestTile, coordinator.currentRootState.boardHighestTile)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertGreaterThan(newGameView.boardHighestTile, 0)
        XCTAssertEqual(newGameView.boardHighestTile, coordinator.currentRootState.boardHighestTile)
    }
}
#endif
