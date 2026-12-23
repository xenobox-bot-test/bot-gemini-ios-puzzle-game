import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewMoveHintAccessibilityEdgeCasesTests: XCTestCase {
    func testEmptyBoardsAcrossSizesReportNoMoveAvailable() {
        let empty3 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 3), count: 3), score: 0)
        let empty4 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 4), count: 4), score: 0)
        let empty5 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 5), count: 5), score: 0)

        for board in [empty3, empty4, empty5] {
            let view = PuzzleRootView(
                state: PuzzleRootState.from(session: GameSession(board: board, bestScore: 0)),
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            XCTAssertNil(view.suggestedMoveDirection)
            XCTAssertEqual(view.moveHintAccessibilityLabel, "No move available")
            for direction in MoveDirection.allCases {
                XCTAssertEqual(view.mergeScore(for: direction), 0)
            }
        }
    }

    func testThreeByThreeBoardAndAllThemesPreserveMoveHint() {
        let board = GameBoard(
            cells: [
                [2, 2, 4],
                [8, 16, 32],
                [64, 128, 256]
            ],
            score: 200
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 200))

        for theme in PuzzleTheme.allCases {
            let view = PuzzleRootView(
                state: state,
                palette: .forTheme(theme),
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            XCTAssertEqual(view.suggestedMoveDirection, .left)
            XCTAssertEqual(view.mergeScore(for: .left), 4)
            XCTAssertEqual(view.mergeScore(for: .up), 0)
            XCTAssertEqual(view.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")
            XCTAssertNotNil(view.body)
        }
    }

    func testMoveUndoAndResetKeepRootViewMoveHintConsistent() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [8, 0, 0, 0],
                [8, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var session = GameSession(board: board, bestScore: 0)
        var generator = SeededGenerator(seed: 55)

        let before = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(before.suggestedMoveDirection, .up)
        XCTAssertEqual(before.mergeScore(for: .up), 16)
        XCTAssertEqual(before.mergeScore(for: .left), 8)
        XCTAssertEqual(before.moveHintAccessibilityLabel, "Suggested move up, +16 merge score")

        _ = session.applyMoveWithoutSpawn(.up)
        let moved = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(moved.suggestedMoveDirection, session.board.bestMoveDirection())

        XCTAssertTrue(session.undo())
        let restored = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(restored.suggestedMoveDirection, .up)
        XCTAssertEqual(restored.mergeScore(for: .up), 16)
        XCTAssertEqual(restored.moveHintAccessibilityLabel, "Suggested move up, +16 merge score")

        session.reset(generator: &generator)
        let resetView = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(resetView.suggestedMoveDirection, session.board.bestMoveDirection())
    }

    func testTieBreakBoardMatchesBestMoveDirection() {
        let tiedBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let view = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: tiedBoard, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        for direction in MoveDirection.allCases {
            XCTAssertEqual(view.mergeScore(for: direction), 8)
        }
        let expected = tiedBoard.bestMoveDirection()
        XCTAssertEqual(view.suggestedMoveDirection, expected)
        XCTAssertEqual(view.moveHintAccessibilityLabel, "Suggested move \(expected!.rawValue), +8 merge score")
    }
}
#endif
