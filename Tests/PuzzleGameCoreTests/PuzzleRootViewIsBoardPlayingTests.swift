import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewIsBoardPlayingTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testPlayingBoardReportsTrue() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells)

        XCTAssertTrue(view.isBoardPlaying)
        XCTAssertEqual(view.isBoardPlaying, view.state.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells, score: 2048)

        XCTAssertFalse(view.isBoardPlaying)
        XCTAssertEqual(view.isBoardPlaying, view.state.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let view = makeRootView(cells: cells, score: 500)

        XCTAssertFalse(view.isBoardPlaying)
        XCTAssertEqual(view.isBoardPlaying, view.state.isBoardPlaying)
    }

    func testIsBoardPlayingFromControllerStateMatchesSummary() {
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

        XCTAssertEqual(view.isBoardPlaying, view.state.boardSummary.isPlaying)
        XCTAssertFalse(view.isBoardPlaying)
    }
}
#endif
