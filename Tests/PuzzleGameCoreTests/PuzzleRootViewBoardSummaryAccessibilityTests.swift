import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardSummaryAccessibilityTests: XCTestCase {
    func testBoardSummaryAccessibilityLabelWithMergeableMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 8
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 16))
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(
            view.boardSummaryAccessibilityLabel,
            "4 by 4 board, highest tile 4, 3 of 16 occupied, 13 empty, merge available"
        )
        XCTAssertNotNil(view.body)
    }

    func testBoardSummaryAccessibilityLabelWithoutMergeableMove() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 320
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 512))
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(
            view.boardSummaryAccessibilityLabel,
            "4 by 4 board, highest tile 4, 16 of 16 occupied, 0 empty, no merges available"
        )
    }

    func testBoardSummaryAccessibilityLabelReflectsFiveByFiveBoard() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fiveByFive,
            generator: SeededGenerator(seed: 15)
        )
        let view = PuzzleRootView(
            state: coordinator.currentRootState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        let summary = coordinator.currentBoardSummary
        XCTAssertTrue(view.boardSummaryAccessibilityLabel.contains("\(summary.size) by \(summary.size) board"))
        XCTAssertTrue(view.boardSummaryAccessibilityLabel.contains("highest tile \(summary.highestTile)"))
        XCTAssertTrue(view.boardSummaryAccessibilityLabel.contains("\(summary.occupiedCells) of \(summary.totalCells) occupied"))
        XCTAssertTrue(view.boardSummaryAccessibilityLabel.contains("\(summary.emptyCells) empty"))
    }
}
#endif
