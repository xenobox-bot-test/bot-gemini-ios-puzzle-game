import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardStatusEdgeCasesTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeRootView(cells: emptyCells)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.state.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeRootView(cells: wonCells, score: 2048)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.state.boardStatus)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeRootView(cells: lostCells, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.state.boardStatus)
        }
    }

    func testControllerWinMoveUndoAndResetSynchronizeRootViewBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        var generator = SeededGenerator(seed: 13)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session)

        let initialView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(initialView.boardStatus, .playing)
        XCTAssertEqual(initialView.boardStatus, initialView.state.boardStatus)

        _ = controller.submit(.left, generator: &generator)
        let wonView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(wonView.boardStatus, .won)
        XCTAssertEqual(wonView.boardStatus, wonView.state.boardStatus)

        XCTAssertTrue(controller.undo())
        let undoneView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(undoneView.boardStatus, .playing)
        XCTAssertEqual(undoneView.boardStatus, undoneView.state.boardStatus)

        controller.reset(generator: &generator)
        let resetView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(resetView.boardStatus, .playing)
        XCTAssertEqual(resetView.boardStatus, resetView.state.boardStatus)
    }

    func testFiveByFiveControllerBoardStatusMatchesSummary() {
        let cells = (0..<5).map { r in
            (0..<5).map { c in
                ((r + c) % 2 == 0) ? 2 : 4
            }
        }
        let session = GameSession(board: GameBoard(cells: cells, score: 1024), bestScore: 2048)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardStatus, view.state.boardSummary.status)
        XCTAssertEqual(view.boardStatus, .lost)
    }
}
#endif
