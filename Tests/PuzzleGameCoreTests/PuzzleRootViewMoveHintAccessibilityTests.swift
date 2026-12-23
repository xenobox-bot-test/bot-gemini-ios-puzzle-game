import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewMoveHintAccessibilityTests: XCTestCase {
    func testMoveHintAccessibilityLabelForMergeSlideAndDeadlock() {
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
            onSelectSize: { _ in }
        )
        XCTAssertEqual(mergeView.suggestedMoveDirection, .up)
        XCTAssertEqual(mergeView.mergeScore(for: .up), 32)
        XCTAssertEqual(mergeView.mergeScore(for: .left), 4)
        XCTAssertEqual(mergeView.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")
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
            onSelectSize: { _ in }
        )
        XCTAssertEqual(slideView.suggestedMoveDirection, .up)
        XCTAssertEqual(slideView.mergeScore(for: .up), 0)
        XCTAssertEqual(slideView.moveHintAccessibilityLabel, "Suggested move up, slide only")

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
            onSelectSize: { _ in }
        )
        XCTAssertNil(deadlockedView.suggestedMoveDirection)
        XCTAssertEqual(deadlockedView.moveHintAccessibilityLabel, "No move available")
    }

    func testMoveHintTracksCoordinatorState() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fiveByFive,
            generator: SeededGenerator(seed: 21)
        )
        let view = PuzzleRootView(
            state: coordinator.currentRootState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        XCTAssertEqual(view.moveHintAccessibilityLabel, coordinator.currentRootState.moveHintAccessibilityLabel)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(view.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }
    }
}
#endif
