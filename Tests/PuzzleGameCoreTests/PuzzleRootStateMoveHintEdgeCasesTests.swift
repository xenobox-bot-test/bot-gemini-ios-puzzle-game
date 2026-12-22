import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateMoveHintEdgeCasesTests: XCTestCase {
    func testEmptyBoardsAcrossSizesReportNoMoveAvailable() {
        let empty3 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 3), count: 3), score: 0)
        let empty4 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 4), count: 4), score: 0)
        let empty5 = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 5), count: 5), score: 0)

        for board in [empty3, empty4, empty5] {
            let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: 0))
            XCTAssertNil(state.suggestedMoveDirection)
            XCTAssertEqual(state.moveHintAccessibilityLabel, "No move available")
            for direction in MoveDirection.allCases {
                XCTAssertEqual(state.mergeScore(for: direction), 0)
            }
        }
    }

    func testThreeByThreeAndFiveByFiveBoardsReportExpectedHints() {
        let board3 = GameBoard(
            cells: [
                [2, 2, 4],
                [8, 16, 32],
                [64, 128, 256]
            ],
            score: 120
        )
        let state3 = PuzzleRootState.from(session: GameSession(board: board3, bestScore: 120))
        XCTAssertEqual(state3.suggestedMoveDirection, .left)
        XCTAssertEqual(state3.mergeScore(for: .left), 4)
        XCTAssertEqual(state3.mergeScore(for: .up), 0)
        XCTAssertEqual(state3.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")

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
        let state5 = PuzzleRootState.from(session: GameSession(board: board5, bestScore: 0))
        XCTAssertEqual(state5.suggestedMoveDirection, .up)
        XCTAssertEqual(state5.mergeScore(for: .up), 32)
        XCTAssertEqual(state5.mergeScore(for: .left), 8)
        XCTAssertEqual(state5.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")
    }

    func testMoveHintQueryDoesNotMutateSessionAndUpdatesWithMoveAndUndo() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [8, 0, 0, 0],
                [8, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 16
        )
        var session = GameSession(board: board, bestScore: 16)
        let initial = PuzzleRootState.from(session: session)
        XCTAssertEqual(initial.suggestedMoveDirection, .up)
        XCTAssertEqual(initial.mergeScore(for: .up), 16)
        XCTAssertEqual(initial.mergeScore(for: .left), 4)
        XCTAssertEqual(session.board, board)
        XCTAssertEqual(session.currentScore, 16)

        _ = session.applyMoveWithoutSpawn(.up)
        let moved = PuzzleRootState.from(session: session)
        XCTAssertEqual(moved.suggestedMoveDirection, moved.board.bestMoveDirection())
        XCTAssertEqual(moved.mergeScore(for: .left), 4)

        XCTAssertTrue(session.undo())
        let restored = PuzzleRootState.from(session: session)
        XCTAssertEqual(restored.suggestedMoveDirection, .up)
        XCTAssertEqual(restored.mergeScore(for: .up), 16)
        XCTAssertEqual(restored.moveHintAccessibilityLabel, "Suggested move up, +16 merge score")
    }

    func testRapidInputFlushAllAndResetKeepMoveHintConsistent() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var controller = RapidInputController(
            session: GameSession(board: board, bestScore: 0),
            maxQueueCapacity: 4
        )
        var generator = SeededGenerator(seed: 77)

        _ = controller.submit(.left, generator: &generator)
        _ = controller.submit(.down, generator: &generator)
        _ = controller.submit(.right, generator: &generator)
        _ = controller.flushAll(generator: &generator)

        let afterFlush = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(afterFlush.suggestedMoveDirection, afterFlush.board.bestMoveDirection())
        if let best = afterFlush.suggestedMoveDirection {
            let score = afterFlush.mergeScore(for: best)
            let expected = score > 0
                ? "Suggested move \(best.rawValue), +\(score) merge score"
                : "Suggested move \(best.rawValue), slide only"
            XCTAssertEqual(afterFlush.moveHintAccessibilityLabel, expected)
        } else {
            XCTAssertEqual(afterFlush.moveHintAccessibilityLabel, "No move available")
        }

        controller.reset(generator: &generator)
        let afterReset = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(afterReset.suggestedMoveDirection, afterReset.board.bestMoveDirection())
        XCTAssertFalse(afterReset.canUndo)
    }

    func testTieBreakAndBestMoveConsistency() {
        let tiedBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let state = PuzzleRootState.from(session: GameSession(board: tiedBoard, bestScore: 0))
        for direction in MoveDirection.allCases {
            XCTAssertEqual(state.mergeScore(for: direction), 8)
        }
        XCTAssertEqual(state.suggestedMoveDirection, tiedBoard.bestMoveDirection())
        XCTAssertEqual(state.moveHintAccessibilityLabel, "Suggested move \(tiedBoard.bestMoveDirection()!.rawValue), +8 merge score")
    }
}
