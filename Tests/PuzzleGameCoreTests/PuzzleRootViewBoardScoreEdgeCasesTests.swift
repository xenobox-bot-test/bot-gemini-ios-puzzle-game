import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardScoreEdgeCasesTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zero = makeRootView(cells: emptyCells, score: 0, bestScore: 100)
            XCTAssertEqual(zero.boardScore, 0)
            XCTAssertEqual(zero.boardScore, zero.state.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scored = makeRootView(cells: fullCells, score: 2048, bestScore: 4096)
            XCTAssertEqual(scored.boardScore, 2048)
            XCTAssertEqual(scored.boardScore, scored.state.boardScore)
        }
    }

    func testControllerMoveUndoAndResetSynchronizeRootViewBoardScore() {
        let cells = [
            [8, 8, 4, 2],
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
        XCTAssertEqual(initialView.boardScore, 0)
        XCTAssertEqual(initialView.boardScore, initialView.state.boardScore)

        _ = controller.submit(.left, generator: &generator)
        let mergedView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(mergedView.boardScore, 16)
        XCTAssertEqual(mergedView.boardScore, mergedView.state.boardScore)

        XCTAssertTrue(controller.undo())
        let undoneView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(undoneView.boardScore, 0)
        XCTAssertEqual(undoneView.boardScore, undoneView.state.boardScore)

        controller.reset(generator: &generator)
        let resetView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(resetView.boardScore, 0)
        XCTAssertEqual(resetView.boardScore, resetView.state.boardScore)
    }

    func testFiveByFiveControllerBoardScoreMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 64
        let session = GameSession(board: GameBoard(cells: cells, score: 1024), bestScore: 2048)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardScore, view.state.boardSummary.score)
        XCTAssertEqual(view.boardScore, 1024)
    }
}
#endif
