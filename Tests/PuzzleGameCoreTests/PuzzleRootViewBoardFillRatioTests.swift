import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardFillRatioTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardReportsZeroFillRatio() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardReportsExpectedFillRatio() {
        let view = makeRootView(cells: [
            [2, 4, 0, 0],
            [0, 8, 0, 0],
            [0, 0, 16, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardFillRatio, 0.25, accuracy: 0.0001)
    }

    func testFullBoardReportsOneFillRatio() {
        let view = makeRootView(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(view.boardFillRatio, 1.0, accuracy: 0.0001)
    }

    func testMatchesStateBoardFillRatio() {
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

        XCTAssertEqual(view.boardFillRatio, state.boardFillRatio, accuracy: 0.0001)
        XCTAssertEqual(view.boardFillRatio, 1.0 / 3.0, accuracy: 0.0001)
    }
}
#endif
