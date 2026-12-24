import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardScoreTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testZeroScoreMatchesState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let view = makeRootView(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(view.boardScore, view.state.boardScore)
        XCTAssertEqual(view.boardScore, 0)
    }

    func testPositiveScoreMatchesState() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells, score: 128)

        XCTAssertEqual(view.boardScore, view.state.boardScore)
        XCTAssertEqual(view.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let view = makeRootView(cells: cells, score: 512)

        XCTAssertEqual(view.boardScore, view.state.boardScore)
        XCTAssertEqual(view.boardScore, 512)
    }

    func testBoardScoreFromControllerStateMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 32
        let session = GameSession(board: GameBoard(cells: cells, score: 256), bestScore: 512)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardScore, view.state.boardSummary.score)
        XCTAssertEqual(view.boardScore, 256)
    }
}
#endif
