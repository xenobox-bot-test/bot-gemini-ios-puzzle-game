import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewOnHintEdgeCasesTests: XCTestCase {
    func testEmptyBoardsAcrossSizesBlockOnHintAndReportNoValidMove() {
        let empty3 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 3), count: 3), score: 0)
        let empty4 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 4), count: 4), score: 0)
        let empty5 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 5), count: 5), score: 0)
        var triggerCount = 0

        for board in [empty3, empty4, empty5] {
            let view = PuzzleRootView(
                state: PuzzleRootState.from(session: GameSession(board: board, bestScore: 0)),
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in },
                onHint: { triggerCount += 1 }
            )
            XCTAssertEqual(view.moveHintButtonAccessibilityHint, "No valid move is currently available")
            view.triggerHint()
            XCTAssertNotNil(view.body)
        }
        XCTAssertEqual(triggerCount, 0)
    }

    func testThreeByThreeAndFiveByFiveBoardsFireOnHintWithExpectedText() {
        let board3 = GameBoard(
            cells: [
                [2, 2, 4],
                [8, 16, 32],
                [64, 128, 256]
            ],
            score: 100
        )
        var count3 = 0
        let view3 = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: board3, bestScore: 100)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: { count3 += 1 }
        )
        XCTAssertEqual(view3.moveHintButtonAccessibilityHint, "Applies the suggested left move for +4 merge score")
        view3.triggerHint()
        XCTAssertEqual(count3, 1)

        let board5 = GameBoard(
            cells: [
                [16, 0, 0, 0, 0],
                [16, 0, 0, 0, 0],
                [4, 4, 0, 0, 0],
                [0, 0, 0, 0, 0],
                [0, 0, 0, 0, 0]
            ],
            score: 0
        )
        var count5 = 0
        let view5 = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: board5, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: { count5 += 1 }
        )
        XCTAssertEqual(view5.moveHintButtonAccessibilityHint, "Applies the suggested up move for +32 merge score")
        view5.triggerHint()
        XCTAssertEqual(count5, 1)
    }

    func testAllThemesPreserveMoveHintButtonAccessibilityHint() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))

        for theme in PuzzleTheme.allCases {
            var count = 0
            let view = PuzzleRootView(
                state: state,
                palette: .forTheme(theme),
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in },
                onHint: { count += 1 }
            )
            XCTAssertEqual(view.moveHintButtonAccessibilityHint, "Applies the suggested left move for +8 merge score")
            XCTAssertNotNil(view.body)
            view.triggerHint()
            XCTAssertEqual(count, 1)
        }
    }

    func testMoveUndoAndResetKeepButtonHintConsistent() {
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
        var generator = SeededGenerator(seed: 67)

        let before = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        XCTAssertEqual(before.moveHintButtonAccessibilityHint, "Applies the suggested up move for +16 merge score")

        _ = session.applyMoveWithoutSpawn(.up)
        XCTAssertTrue(session.undo())
        let restored = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        XCTAssertEqual(restored.moveHintButtonAccessibilityHint, "Applies the suggested up move for +16 merge score")

        session.reset(generator: &generator)
        let resetView = PuzzleRootView(
            state: PuzzleRootState.from(session: session),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        if let direction = session.board.bestMoveDirection() {
            let score = session.board.mergeScore(for: direction)
            let expected = score > 0
                ? "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
                : "Applies the suggested \(direction.rawValue) move"
            XCTAssertEqual(resetView.moveHintButtonAccessibilityHint, expected)
        } else {
            XCTAssertEqual(resetView.moveHintButtonAccessibilityHint, "No valid move is currently available")
        }
    }
}
#endif
