import XCTest
@testable import PuzzleGameCore

final class PuzzleRootAccessibilityRapidInputTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewAccessibilityUpdatesAfterRapidInputMergeAndFlush() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let session = GameSession(board: board, bestScore: 0)
        var controller = RapidInputController(session: session, maxQueueCapacity: 2)
        var generator = SeededGenerator(seed: 12345)

        let initialState = PuzzleRootState.from(controller: controller)
        let initialView = PuzzleRootView(
            state: initialState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(initialView.statusAnnouncementAccessibilityLabel, "Score 0, highest tile 2")
        _ = initialView.body

        let firstResult = controller.submit(.left, generator: &generator)
        if case .executed(let outcome, _) = firstResult {
            XCTAssertTrue(outcome.moved)
            XCTAssertEqual(outcome.scoreGained, 4)
        } else {
            XCTFail("Expected executed move result")
        }

        let afterMoveState = PuzzleRootState.from(controller: controller)
        let afterMoveView = PuzzleRootView(
            state: afterMoveState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(afterMoveView.statusAnnouncementAccessibilityLabel, "Score 4, highest tile 4")
        XCTAssertEqual(
            afterMoveView.rootAccessibilitySummary,
            "\(afterMoveState.headerAccessibilityLabel), \(afterMoveState.boardAccessibilityLabel), \(afterMoveState.statusAnnouncement)"
        )
        _ = afterMoveView.body

        let queued = controller.submit(.right, generator: &generator)
        XCTAssertEqual(queued, .queued(depth: 1))
        let whileQueuedState = PuzzleRootState.from(controller: controller)
        let whileQueuedView = PuzzleRootView(
            state: whileQueuedState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(whileQueuedView.statusAnnouncementAccessibilityLabel, "Score 4, highest tile 4")

        _ = controller.flushAll(generator: &generator)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        let flushedState = PuzzleRootState.from(controller: controller)
        let flushedView = PuzzleRootView(
            state: flushedState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(flushedView.statusAnnouncementAccessibilityLabel, flushedState.statusAnnouncement)
        _ = flushedView.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewAccessibilityUnchangedWhenRapidInputIgnoredOnWonBoard() {
        let wonBoard = GameBoard(
            cells: [
                [2048, 0, 0, 0],
                [0, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 4096
        )
        var controller = RapidInputController(session: GameSession(board: wonBoard, bestScore: 4096))
        var generator = SeededGenerator(seed: 99)

        let ignored = controller.submit(.left, generator: &generator)
        XCTAssertEqual(ignored, .ignoredGameInactive)

        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            palette: .forTheme(.dark),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(view.statusAnnouncementAccessibilityLabel, "You won with score 4096")
        XCTAssertTrue(view.rootAccessibilitySummary.contains("You won with score 4096"))
        _ = view.body
    }
    #endif
}
