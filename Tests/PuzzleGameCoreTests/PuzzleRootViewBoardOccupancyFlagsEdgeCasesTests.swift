import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            XCTAssertTrue(emptyView.isBoardEmpty)
            XCTAssertFalse(emptyView.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleView = makeRootView(cells: singleCells)
            XCTAssertFalse(singleView.isBoardEmpty)
            XCTAssertFalse(singleView.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullView = makeRootView(cells: fullCells)
            XCTAssertFalse(fullView.isBoardEmpty)
            XCTAssertTrue(fullView.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let view = makeRootView(cells: cells, score: 100)

        XCTAssertFalse(view.isBoardEmpty)
        XCTAssertFalse(view.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let store = InMemoryGameStateStore()
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        try? store.save(GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )

        let initialView = makeRootView(state: coordinator.state)
        XCTAssertTrue(initialView.isBoardFull)
        XCTAssertFalse(initialView.isBoardEmpty)

        coordinator.handle(.move(.left))
        let movedView = makeRootView(state: coordinator.state)
        XCTAssertEqual(movedView.isBoardFull, coordinator.state.isBoardFull)
        XCTAssertEqual(movedView.isBoardEmpty, coordinator.state.isBoardEmpty)

        coordinator.handle(.undo)
        let undoneView = makeRootView(state: coordinator.state)
        XCTAssertTrue(undoneView.isBoardFull)
        XCTAssertFalse(undoneView.isBoardEmpty)

        coordinator.handle(.startNewGame)
        let resetView = makeRootView(state: coordinator.state)
        XCTAssertEqual(resetView.isBoardFull, coordinator.state.isBoardFull)
        XCTAssertEqual(resetView.isBoardEmpty, coordinator.state.isBoardEmpty)
    }
}
#endif
