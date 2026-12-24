import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardSizeEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            let emptyView = makeRootView(cells: emptyCells)
            XCTAssertEqual(emptyView.boardSize, n)
            XCTAssertEqual(emptyView.boardSize, emptyView.state.boardSize)
            XCTAssertEqual(emptyView.boardSize, emptyView.state.selectedSize.rawValue)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertEqual(singleView.boardSize, n)
            XCTAssertEqual(singleView.boardSize, singleView.state.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells, score: 256)
            XCTAssertEqual(fullView.boardSize, n)
            XCTAssertEqual(fullView.boardSize, fullView.state.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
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
        XCTAssertEqual(initialView.boardSize, 4)
        XCTAssertEqual(initialView.boardSize, coordinator.currentRootState.boardSize)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardSize, 4)
        XCTAssertEqual(afterMoveView.boardSize, coordinator.currentRootState.boardSize)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterUndoView.boardSize, initialView.boardSize)
        XCTAssertEqual(afterUndoView.boardSize, coordinator.currentRootState.boardSize)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(newGameView.boardSize, 4)
        XCTAssertEqual(newGameView.boardSize, coordinator.currentRootState.boardSize)
    }

    func testBoardSizeRemainsConsistentThroughRapidInputController() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let cells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
            let controller = RapidInputController(session: session, maxQueueCapacity: 4)
            let view = makeRootView(state: PuzzleRootState.from(controller: controller))
            XCTAssertEqual(view.boardSize, n)
            XCTAssertEqual(view.boardSize, view.state.boardSize)
        }
    }
}
#endif
