import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewIsBoardWonTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testPlayingBoardReportsFalse() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells)

        XCTAssertFalse(view.isBoardWon)
        XCTAssertEqual(view.isBoardWon, view.state.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells, score: 2048)

        XCTAssertTrue(view.isBoardWon)
        XCTAssertEqual(view.isBoardWon, view.state.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let view = makeRootView(cells: cells, score: 500)

        XCTAssertFalse(view.isBoardWon)
        XCTAssertEqual(view.isBoardWon, view.state.isBoardWon)
    }

    func testIsBoardWonFromControllerStateMatchesSummary() {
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

        XCTAssertEqual(view.isBoardWon, view.state.boardSummary.isWon)
        XCTAssertTrue(view.isBoardWon)
    }
}
#endif
