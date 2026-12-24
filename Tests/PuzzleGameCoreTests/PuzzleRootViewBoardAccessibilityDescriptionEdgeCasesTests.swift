import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyView.boardAccessibilityDescription, emptyView.state.boardAccessibilityDescription)
            XCTAssertTrue(emptyView.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(emptyView.boardAccessibilityDescription.contains("highest tile 0"))
            XCTAssertTrue(emptyView.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleView.boardAccessibilityDescription, singleView.state.boardAccessibilityDescription)
            XCTAssertTrue(singleView.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(singleView.boardAccessibilityDescription.contains("highest tile 2"))
            XCTAssertTrue(singleView.boardAccessibilityDescription.contains("no merges available"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells, score: 256)
            XCTAssertEqual(fullView.boardAccessibilityDescription, fullView.state.boardAccessibilityDescription)
            XCTAssertTrue(fullView.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(fullView.boardAccessibilityDescription.contains("score 256"))
            XCTAssertTrue(fullView.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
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
        XCTAssertEqual(initialView.boardAccessibilityDescription, coordinator.currentRootState.boardAccessibilityDescription)
        XCTAssertTrue(initialView.boardAccessibilityDescription.contains("4 by 4 board, 25% full"))
        XCTAssertTrue(initialView.boardAccessibilityDescription.contains("highest tile 8"))
        XCTAssertTrue(initialView.boardAccessibilityDescription.contains("merge available"))

        coordinator.submit(.left)
        let afterMoveView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterMoveView.boardAccessibilityDescription, coordinator.currentRootState.boardAccessibilityDescription)
        XCTAssertTrue(afterMoveView.boardAccessibilityDescription.contains("highest tile 16"))
        XCTAssertTrue(afterMoveView.boardAccessibilityDescription.contains("score 16"))

        XCTAssertTrue(coordinator.undo())
        let afterUndoView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(afterUndoView.boardAccessibilityDescription, coordinator.currentRootState.boardAccessibilityDescription)
        XCTAssertEqual(afterUndoView.boardAccessibilityDescription, initialView.boardAccessibilityDescription)

        coordinator.startNewGame()
        let newGameView = makeRootView(state: coordinator.currentRootState)
        XCTAssertEqual(newGameView.boardAccessibilityDescription, coordinator.currentRootState.boardAccessibilityDescription)
        XCTAssertTrue(newGameView.boardAccessibilityDescription.contains("score 0"))
    }
}
#endif
