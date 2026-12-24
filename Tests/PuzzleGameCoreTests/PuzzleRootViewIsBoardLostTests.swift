import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewIsBoardLostTests: XCTestCase {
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

        XCTAssertFalse(view.isBoardLost)
        XCTAssertEqual(view.isBoardLost, view.state.isBoardLost)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let view = makeRootView(cells: cells, score: 2048)

        XCTAssertFalse(view.isBoardLost)
        XCTAssertEqual(view.isBoardLost, view.state.isBoardLost)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let view = makeRootView(cells: cells, score: 500)

        XCTAssertTrue(view.isBoardLost)
        XCTAssertEqual(view.isBoardLost, view.state.isBoardLost)
    }

    func testIsBoardLostFromControllerStateMatchesSummary() {
        let cells = (0..<5).map { r in
            (0..<5).map { c in
                (r + c).isMultiple(of: 2) ? 2 : 4
            }
        }
        let session = GameSession(board: GameBoard(cells: cells, score: 500), bestScore: 500)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.isBoardLost, view.state.boardSummary.isLost)
        XCTAssertTrue(view.isBoardLost)
    }
}
#endif
