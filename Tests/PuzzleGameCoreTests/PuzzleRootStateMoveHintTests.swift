import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateMoveHintTests: XCTestCase {
    func testRootStateMoveHintForMergeSlideAndDeadlock() {
        let mergeBoard = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let mergeState = PuzzleRootState.from(session: GameSession(board: mergeBoard, bestScore: 0))
        XCTAssertEqual(mergeState.suggestedMoveDirection, .up)
        XCTAssertEqual(mergeState.mergeScore(for: .up), 32)
        XCTAssertEqual(mergeState.mergeScore(for: .left), 4)
        XCTAssertEqual(mergeState.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")

        let slideBoard = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 0
        )
        let slideState = PuzzleRootState.from(session: GameSession(board: slideBoard, bestScore: 0))
        XCTAssertEqual(slideState.suggestedMoveDirection, .up)
        XCTAssertEqual(slideState.mergeScore(for: .up), 0)
        XCTAssertEqual(slideState.moveHintAccessibilityLabel, "Suggested move up, slide only")

        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let deadlockedState = PuzzleRootState.from(session: GameSession(board: deadlockedBoard, bestScore: 500))
        XCTAssertNil(deadlockedState.suggestedMoveDirection)
        XCTAssertEqual(deadlockedState.moveHintAccessibilityLabel, "No move available")
    }

    func testRootStateMoveHintUpdatesAcrossControllerMoveAndUndo() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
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
        var generator = SeededGenerator(seed: 101)

        let before = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(before.suggestedMoveDirection, .left)
        XCTAssertEqual(before.mergeScore(for: .left), 8)
        XCTAssertEqual(before.moveHintAccessibilityLabel, "Suggested move left, +8 merge score")

        _ = controller.submit(.left, generator: &generator)
        _ = controller.flushAll(generator: &generator)
        let after = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(after.suggestedMoveDirection, after.board.bestMoveDirection())

        XCTAssertTrue(controller.undo())
        let restored = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(restored.suggestedMoveDirection, .left)
        XCTAssertEqual(restored.mergeScore(for: .left), 8)
        XCTAssertEqual(restored.moveHintAccessibilityLabel, "Suggested move left, +8 merge score")
    }
}
