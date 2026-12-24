import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardHighestTileTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardReportsZeroHighestTile() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardHighestTile, 0)
        XCTAssertEqual(view.boardHighestTile, view.state.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let view = makeRootView(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(view.boardHighestTile, 64)
        XCTAssertEqual(view.boardHighestTile, view.state.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let view = makeRootView(cells: cells, score: 4000)

        XCTAssertEqual(view.boardHighestTile, 2048)
        XCTAssertEqual(view.boardHighestTile, view.state.boardHighestTile)
    }
}
#endif
