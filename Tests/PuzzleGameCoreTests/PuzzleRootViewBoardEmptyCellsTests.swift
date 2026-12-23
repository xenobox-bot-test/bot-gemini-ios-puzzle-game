import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardEmptyCellsTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardReportsAllCellsEmpty() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardReportsExpectedEmptyCells() {
        let view = makeRootView(cells: [
            [2, 4, 0, 0],
            [0, 8, 0, 0],
            [0, 0, 16, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardEmptyCells, 12)
    }

    func testFullBoardReportsZeroEmptyCells() {
        let view = makeRootView(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(view.boardEmptyCells, 0)
    }

    func testMatchesStateBoardEmptyCells() {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: [
            [2, 0, 4],
            [0, 2, 0],
            [0, 0, 0]
        ], score: 8), bestScore: 8))
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardEmptyCells, state.boardEmptyCells)
        XCTAssertEqual(view.boardEmptyCells, 6)
    }
}
#endif
