import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardTotalCellsTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testFourByFourBoardReportsSixteenTotalCells() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardTotalCells, 16)
        XCTAssertEqual(view.boardTotalCells, view.state.boardTotalCells)
    }

    func testFiveByFiveBoardReportsTwentyFiveTotalCells() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let view = makeRootView(cells: cells)

        XCTAssertEqual(view.boardTotalCells, 25)
        XCTAssertEqual(view.boardTotalCells, view.state.boardTotalCells)
    }

    func testPartiallyFilledBoardMatchesOccupiedPlusEmptyCells() {
        let view = makeRootView(cells: [
            [2, 4, 0, 0],
            [0, 8, 0, 0],
            [0, 0, 16, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardTotalCells, 16)
        XCTAssertEqual(view.boardOccupiedCells + view.boardEmptyCells, view.boardTotalCells)
    }
}
#endif
