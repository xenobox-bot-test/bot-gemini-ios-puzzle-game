import Foundation
import XCTest
@testable import PuzzleGameCore

final class RapidInputRegressionTests: XCTestCase {
    func testMinimumQueueCapacityOfOneAcceptsSingleQueuedMoveAndDropsSecond() {
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board), maxQueueCapacity: 1)
        var generator = SeededGenerator(seed: 707)

        _ = controller.submit(.right, generator: &generator)
        XCTAssertTrue(controller.isAnimating)
        XCTAssertEqual(controller.submit(.down, generator: &generator), .queued(depth: 1))
        XCTAssertEqual(controller.submit(.left, generator: &generator), .droppedQueueFull)
        XCTAssertEqual(controller.pendingDirections, [.down])

        let drained = controller.finishAnimationAndAdvance(generator: &generator)
        guard case .executed(let outcome, _) = drained else {
            return XCTFail("Expected single queued move to execute")
        }
        XCTAssertTrue(outcome.moved)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
    }

    func testRepeatedFinishAnimationCallsWhenIdleReturnNilSafely() {
        var generator = SeededGenerator(seed: 808)
        let session = GameSession(size: .fourByFour, generator: &generator)
        var controller = RapidInputController(session: session)

        XCTAssertFalse(controller.isAnimating)
        XCTAssertNil(controller.finishAnimationAndAdvance(generator: &generator))
        XCTAssertNil(controller.finishAnimationAndAdvance(generator: &generator))
        XCTAssertFalse(controller.isAnimating)
        XCTAssertEqual(controller.session, session)
    }

    func testClearQueueCancelsPendingMovesWithoutMutatingSession() {
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board))
        var generator = SeededGenerator(seed: 909)

        _ = controller.submit(.left, generator: &generator)
        let sessionAfterFirstMove = controller.session
        XCTAssertEqual(controller.submit(.right, generator: &generator), .queued(depth: 1))

        controller.clearQueue()

        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertFalse(controller.isAnimating)
        XCTAssertEqual(controller.session, sessionAfterFirstMove)
    }

    func testWinningMoveClearsAnimationAndRejectsFollowUpInputs() {
        let board = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board))
        var generator = SeededGenerator(seed: 1010)

        let winningResult = controller.submit(.left, generator: &generator)
        guard case .executed(let outcome, _) = winningResult else {
            return XCTFail("Expected winning move to execute immediately")
        }
        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(controller.session.board.status, .won)
        XCTAssertFalse(controller.isAnimating)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertEqual(controller.submit(.right, generator: &generator), .ignoredGameInactive)
    }

    func testFiveByFiveDailyChallengeQueuePersistsAndRestoresCleanly() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-daily-5x5-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("daily.json")
        let store = FileGameStateStore(fileURL: fileURL)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        var generator = DailyChallengeSeed(date: date).makeGenerator()
        let session = GameSession.startingDailyChallenge(date: date, size: .fiveByFive)
        var controller = RapidInputController(session: session, maxQueueCapacity: 3)

        _ = controller.submit(.left, generator: &generator)
        _ = controller.submit(.up, generator: &generator)
        _ = controller.submit(.right, generator: &generator)
        _ = controller.flushAll(generator: &generator)

        try store.save(controller.session)
        let restored = try XCTUnwrap(store.load())

        XCTAssertEqual(restored.selectedSize, .fiveByFive)
        XCTAssertEqual(restored.board.size, 5)
        XCTAssertEqual(restored, controller.session)
    }
}
