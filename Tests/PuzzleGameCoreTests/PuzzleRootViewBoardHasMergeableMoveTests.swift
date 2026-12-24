import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardHasMergeableMoveTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardReportsNoMergeableMove() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(view.boardHasMergeableMove)
        XCTAssertEqual(view.boardHasMergeableMove, view.state.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontal = makeRootView(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontal.boardHasMergeableMove)
        XCTAssertEqual(horizontal.boardHasMergeableMove, horizontal.state.boardHasMergeableMove)

        let vertical = makeRootView(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vertical.boardHasMergeableMove)
        XCTAssertEqual(vertical.boardHasMergeableMove, vertical.state.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let view = makeRootView(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(view.boardHasMergeableMove)
        XCTAssertEqual(view.boardHasMergeableMove, view.state.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let view = makeRootView(cells: cells, score: 64)

        XCTAssertTrue(view.boardHasMergeableMove)
        XCTAssertEqual(view.boardHasMergeableMove, view.state.boardHasMergeableMove)
    }
}
#endif
