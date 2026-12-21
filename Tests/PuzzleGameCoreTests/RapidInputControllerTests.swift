import Foundation
import XCTest
@testable import PuzzleGameCore

final class RapidInputControllerTests: XCTestCase {
    func testRapidBurstPreservesFIFOExecutionOrder() {
        let board = GameBoard(cells: [
            [0, 2, 0, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board), maxQueueCapacity: 4)
        var generator = SeededGenerator(seed: 100)

        let first = controller.submit(.left, generator: &generator)
        guard case .executed(let firstOutcome, let firstTransitions) = first else {
            return XCTFail("Expected immediate execution for first input")
        }
        XCTAssertTrue(firstOutcome.moved)
        XCTAssertEqual(firstOutcome.scoreGained, 4)
        XCTAssertFalse(firstTransitions.isEmpty)
        XCTAssertTrue(controller.isAnimating)

        XCTAssertEqual(controller.submit(.right, generator: &generator), .queued(depth: 1))
        XCTAssertEqual(controller.submit(.down, generator: &generator), .queued(depth: 2))
        XCTAssertEqual(controller.pendingDirections, [.right, .down])

        let second = controller.finishAnimationAndAdvance(generator: &generator)
        guard case .executed(let secondOutcome, _) = second else {
            return XCTFail("Expected queued right move to execute")
        }
        XCTAssertTrue(secondOutcome.moved)
        XCTAssertEqual(controller.pendingDirections, [.down])

        let third = controller.finishAnimationAndAdvance(generator: &generator)
        guard case .executed(let thirdOutcome, _) = third else {
            return XCTFail("Expected queued down move to execute")
        }
        XCTAssertTrue(thirdOutcome.moved)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
    }

    func testQueueCapacityLimitDropsOverflowSafely() {
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board), maxQueueCapacity: 2)
        var generator = SeededGenerator(seed: 202)

        _ = controller.submit(.right, generator: &generator)
        XCTAssertEqual(controller.submit(.down, generator: &generator), .queued(depth: 1))
        XCTAssertEqual(controller.submit(.left, generator: &generator), .queued(depth: 2))
        XCTAssertEqual(controller.submit(.up, generator: &generator), .droppedQueueFull)
        XCTAssertEqual(controller.pendingDirections, [.down, .left])
    }

    func testGameOverIgnoresQueuedAndIncomingInputs() {
        let fullLostBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ])
        var controller = RapidInputController(session: GameSession(board: fullLostBoard))
        var generator = SeededGenerator(seed: 303)

        XCTAssertEqual(controller.submit(.left, generator: &generator), .ignoredGameInactive)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertFalse(controller.isAnimating)
    }

    func testUndoResetAndBoardSizeChangeClearPendingQueue() {
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board))
        var generator = SeededGenerator(seed: 404)

        _ = controller.submit(.left, generator: &generator)
        _ = controller.submit(.right, generator: &generator)
        XCTAssertEqual(controller.pendingDirections.count, 1)

        XCTAssertTrue(controller.undo())
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertFalse(controller.isAnimating)
        XCTAssertEqual(controller.session.board, board)

        _ = controller.submit(.right, generator: &generator)
        _ = controller.submit(.down, generator: &generator)
        controller.reset(generator: &generator)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertFalse(controller.isAnimating)
        XCTAssertEqual(controller.session.currentScore, 0)

        _ = controller.submit(.left, generator: &generator)
        _ = controller.submit(.up, generator: &generator)
        controller.changeBoardSize(.fiveByFive, generator: &generator)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertEqual(controller.session.selectedSize, .fiveByFive)
        XCTAssertEqual(controller.session.board.size, 5)
    }

    func testFinishAnimationSkipsNoOpQueuedMoveAndExecutesNextValidMove() {
        let board = GameBoard(cells: [
            [8, 16, 16, 64],
            [16, 32, 64, 128],
            [32, 64, 128, 256],
            [0, 128, 256, 512]
        ])
        var controller = RapidInputController(session: GameSession(board: board))
        var generator = SeededGenerator(seed: 505)

        _ = controller.submit(.down, generator: &generator)
        XCTAssertEqual(controller.submit(.up, generator: &generator), .queued(depth: 1))
        XCTAssertEqual(controller.submit(.left, generator: &generator), .queued(depth: 2))

        let advanced = controller.finishAnimationAndAdvance(generator: &generator)
        guard case .executed(let outcome, _) = advanced else {
            return XCTFail("Expected valid queued left move after skipping no-op upward move")
        }
        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(outcome.scoreGained, 32)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
    }

    func testFlushAllDrainsEntireQueueSequentially() {
        let board = GameBoard(cells: [
            [0, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board), maxQueueCapacity: 4)
        var generator = SeededGenerator(seed: 606)

        _ = controller.submit(.right, generator: &generator)
        _ = controller.submit(.down, generator: &generator)
        _ = controller.submit(.left, generator: &generator)
        _ = controller.submit(.up, generator: &generator)

        let drained = controller.flushAll(generator: &generator)
        XCTAssertEqual(drained.count, 3)
        XCTAssertTrue(controller.pendingDirections.isEmpty)
        XCTAssertFalse(controller.isAnimating)
    }

    func testEndToEndMilestoneIntegrationDailySeedSwipeQueuePersistAndRestore() throws {
        let challengeDate = Date(timeIntervalSince1970: 1_797_811_200)
        var generator = DailyChallengeSeed(date: challengeDate).makeGenerator()
        let initialSession = GameSession.startingDailyChallenge(date: challengeDate, size: .fourByFour)
        var controller = RapidInputController(session: initialSession, maxQueueCapacity: 4)
        let swipeMapper = SwipeGestureMapper(minimumDistance: 24, axisDominanceRatio: 1.2)
        let store = InMemoryGameStateStore()

        let vectors = [
            SwipeVector(dx: -80, dy: 5),
            SwipeVector(dx: 0, dy: 80),
            SwipeVector(dx: 80, dy: -5),
            SwipeVector(dx: 5, dy: -80)
        ]

        for vector in vectors {
            if let direction = swipeMapper.direction(for: vector) {
                _ = controller.submit(direction, generator: &generator)
            }
        }
        _ = controller.flushAll(generator: &generator)

        try store.save(controller.session)
        let restored = try XCTUnwrap(store.load())

        XCTAssertEqual(restored, controller.session)
        XCTAssertGreaterThanOrEqual(restored.bestScore, restored.currentScore)
    }
}
