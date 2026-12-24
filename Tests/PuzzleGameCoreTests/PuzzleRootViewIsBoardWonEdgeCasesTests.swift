import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewIsBoardWonEdgeCasesTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeRootView(cells: emptyCells)
            XCTAssertFalse(playing.isBoardWon)
            XCTAssertEqual(playing.isBoardWon, playing.state.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeRootView(cells: wonCells, score: 2048)
            XCTAssertTrue(won.isBoardWon)
            XCTAssertEqual(won.isBoardWon, won.state.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeRootView(cells: lostCells, score: 512)
            XCTAssertFalse(lost.isBoardWon)
            XCTAssertEqual(lost.isBoardWon, lost.state.isBoardWon)
        }
    }

    func testControllerWinMoveUndoAndResetSynchronizeRootViewIsBoardWon() {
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
        XCTAssertFalse(initialView.isBoardWon)
        XCTAssertEqual(initialView.isBoardWon, initialView.state.isBoardWon)

        _ = controller.submit(.left, generator: &generator)
        let wonView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertTrue(wonView.isBoardWon)
        XCTAssertEqual(wonView.isBoardWon, wonView.state.isBoardWon)

        XCTAssertTrue(controller.undo())
        let undoneView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(undoneView.isBoardWon)
        XCTAssertEqual(undoneView.isBoardWon, undoneView.state.isBoardWon)

        controller.reset(generator: &generator)
        let resetView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(resetView.isBoardWon)
        XCTAssertEqual(resetView.isBoardWon, resetView.state.isBoardWon)
    }

    func testFiveByFiveControllerIsBoardWonMatchesSummary() {
        let cells = (0..<5).map { r in
            (0..<5).map { c in
                (r + c).isMultiple(of: 2) ? 2 : 4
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

        XCTAssertEqual(view.isBoardWon, view.state.boardSummary.isWon)
        XCTAssertFalse(view.isBoardWon)
    }
}
#endif
