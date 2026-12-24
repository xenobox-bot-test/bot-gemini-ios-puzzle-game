import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardFillPercentageEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyView.boardFillPercentage, 0)
            XCTAssertEqual(emptyView.boardFillPercentage, emptyView.state.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleView.boardFillPercentage, expectedSingle)
            XCTAssertEqual(singleView.boardFillPercentage, singleView.state.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells, score: 256)
            XCTAssertEqual(fullView.boardFillPercentage, 100)
            XCTAssertEqual(fullView.boardFillPercentage, fullView.state.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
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
        XCTAssertEqual(initialView.boardFillPercentage, 25)
        XCTAssertEqual(initialView.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(afterMoveView.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(afterMoveView.boardFillPercentage, 100)

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterUndoView.boardFillPercentage, 25)
        XCTAssertEqual(afterUndoView.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(newGameView.boardFillPercentage, coordinator.currentRootState.boardFillPercentage)
        XCTAssertGreaterThan(newGameView.boardFillPercentage, 0)
    }
}
#endif
