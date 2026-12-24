import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardStatusTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testPlayingStatusMatchesState() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells)

        XCTAssertEqual(view.boardStatus, .playing)
        XCTAssertEqual(view.boardStatus, view.state.boardStatus)
    }

    func testWonStatusMatchesState() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells, score: 2048)

        XCTAssertEqual(view.boardStatus, .won)
        XCTAssertEqual(view.boardStatus, view.state.boardStatus)
    }

    func testLostStatusMatchesState() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let view = makeRootView(cells: cells, score: 500)

        XCTAssertEqual(view.boardStatus, .lost)
        XCTAssertEqual(view.boardStatus, view.state.boardStatus)
    }

    func testBoardStatusFromControllerStateMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2048
        let session = GameSession(board: GameBoard(cells: cells, score: 2048), bestScore: 2048)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardStatus, view.state.boardSummary.status)
        XCTAssertEqual(view.boardStatus, .won)
    }
}
#endif
