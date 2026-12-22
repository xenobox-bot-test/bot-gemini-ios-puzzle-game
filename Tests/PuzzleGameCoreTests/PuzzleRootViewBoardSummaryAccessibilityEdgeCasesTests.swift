import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardSummaryAccessibilityEdgeCasesTests: XCTestCase {
    func testEmptyFourByFourAndFiveByFiveBoards() {
        let emptyFour = GameBoard(size: 4)
        let fourView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: emptyFour, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(
            fourView.boardSummaryAccessibilityLabel,
            "4 by 4 board, highest tile 0, 0 of 16 occupied, 16 empty, no merges available"
        )

        let emptyFive = GameBoard(size: 5)
        let fiveView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: emptyFive, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(
            fiveView.boardSummaryAccessibilityLabel,
            "5 by 5 board, highest tile 0, 0 of 25 occupied, 25 empty, no merges available"
        )
    }

    func testFullBoardWithSingleMergeablePair() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 8, 8]
            ],
            score: 120
        )
        let view = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: board, bestScore: 200)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(
            view.boardSummaryAccessibilityLabel,
            "4 by 4 board, highest tile 8, 16 of 16 occupied, 0 empty, merge available"
        )
    }

    func testWinningBoardAndRapidInputControllerUndoRoundTrip() {
        let board = GameBoard(
            cells: [
                [1024, 1024, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 10000
        )
        var controller = RapidInputController(session: GameSession(board: board, bestScore: 10000), maxQueueCapacity: 4)
        var generator = SeededGenerator(seed: 19)

        let beforeView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(
            beforeView.boardSummaryAccessibilityLabel,
            "4 by 4 board, highest tile 1024, 2 of 16 occupied, 14 empty, merge available"
        )

        _ = controller.submit(.left, generator: &generator)
        let afterView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(afterView.state.boardSummary.status, .won)
        XCTAssertTrue(afterView.boardSummaryAccessibilityLabel.contains("highest tile 2048"))

        XCTAssertTrue(controller.undo())
        let undoneView = PuzzleRootView(
            state: PuzzleRootState.from(controller: controller),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(undoneView.boardSummaryAccessibilityLabel, beforeView.boardSummaryAccessibilityLabel)
    }
}
#endif
