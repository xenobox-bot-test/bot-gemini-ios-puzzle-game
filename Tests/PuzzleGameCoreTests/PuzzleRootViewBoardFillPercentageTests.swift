import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardFillPercentageTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardReportsZeroFillPercentage() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardFillPercentage, 0)
        XCTAssertEqual(view.boardFillPercentage, view.state.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyFillPercentage() {
        let view = makeRootView(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(view.boardFillPercentage, 50)
        XCTAssertEqual(view.boardFillPercentage, view.state.boardFillPercentage)
    }

    func testFullBoardReportsHundredFillPercentage() {
        let view = makeRootView(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(view.boardFillPercentage, 100)
        XCTAssertEqual(view.boardFillPercentage, view.state.boardFillPercentage)
    }

    func testFiveByFiveBoardMatchesState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let view = makeRootView(cells: cells, score: 16)

        XCTAssertEqual(view.boardFillPercentage, 8)
        XCTAssertEqual(view.boardFillPercentage, view.state.boardFillPercentage)
    }
}
#endif
