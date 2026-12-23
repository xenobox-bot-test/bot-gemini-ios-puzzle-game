import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewOnHintTests: XCTestCase {
    func testMoveHintButtonAccessibilityHintForMergeSlideAndDeadlock() {
        let mergeBoard = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let mergeView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: mergeBoard, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        XCTAssertEqual(
            mergeView.moveHintButtonAccessibilityHint,
            "Applies the suggested up move for +32 merge score"
        )
        XCTAssertNotNil(mergeView.body)

        let slideBoard = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 0
        )
        let slideView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: slideBoard, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        XCTAssertEqual(slideView.moveHintButtonAccessibilityHint, "Applies the suggested up move")

        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let deadlockedView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: deadlockedBoard, bestScore: 500)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: {}
        )
        XCTAssertEqual(
            deadlockedView.moveHintButtonAccessibilityHint,
            "No valid move is currently available"
        )
    }

    func testTriggerHintInvokesCallbackOnlyWhenMoveIsAvailable() {
        let validBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var triggerCount = 0
        let validView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: validBoard, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: { triggerCount += 1 }
        )
        validView.triggerHint()
        XCTAssertEqual(triggerCount, 1)

        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let deadlockedView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: deadlockedBoard, bestScore: 500)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onHint: { triggerCount += 1 }
        )
        deadlockedView.triggerHint()
        XCTAssertEqual(triggerCount, 1)

        let nilCallbackView = PuzzleRootView(
            state: PuzzleRootState.from(session: GameSession(board: validBoard, bestScore: 0)),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        nilCallbackView.triggerHint()
        XCTAssertEqual(triggerCount, 1)
    }
}
#endif
