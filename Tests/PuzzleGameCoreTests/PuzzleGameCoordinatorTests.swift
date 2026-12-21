import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorTests: XCTestCase {
    func testCoordinatorRestoresPersistedSessionWithoutError() throws {
        let store = InMemoryGameStateStore()
        var seed = SeededGenerator(seed: 111)
        var saved = GameSession(size: .fourByFour, bestScore: 64, generator: &seed)
        _ = saved.applyMove(.left, generator: &seed)
        try store.save(saved)

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 222))

        XCTAssertNil(coordinator.lastRestoreError)
        XCTAssertEqual(coordinator.currentSession, saved)
        XCTAssertEqual(coordinator.currentRootState.bestScore, saved.bestScore)
    }

    func testCoordinatorFallsBackToNewGameAndRecordsErrorOnCorruptedData() {
        let store = InMemoryGameStateStore()
        store.storeRawData(Data("corrupted-payload".utf8))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fiveByFive,
            generator: SeededGenerator(seed: 333)
        )

        XCTAssertEqual(coordinator.lastRestoreError, .corruptedData)
        XCTAssertEqual(coordinator.currentSession.selectedSize, .fiveByFive)
        XCTAssertEqual(coordinator.currentSession.board.size, 5)
        XCTAssertEqual(coordinator.currentSession.board.emptyPositions().count, 23)
    }

    func testCoordinatorAutoSavesAcrossMoveUndoResizeAndNewGame() throws {
        let store = InMemoryGameStateStore()
        var seed = SeededGenerator(seed: 444)
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(store: store, generator: seed)
        _ = coordinator.submit(.left)
        XCTAssertNil(coordinator.lastSaveError)
        XCTAssertEqual(try store.load()?.currentScore, 8)
        XCTAssertEqual(try store.load()?.bestScore, 8)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(try store.load()?.currentScore, 0)
        XCTAssertEqual(try store.load()?.bestScore, 8)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(try store.load()?.selectedSize, .fiveByFive)
        XCTAssertEqual(try store.load()?.bestScore, 8)

        coordinator.startNewGame()
        XCTAssertEqual(try store.load()?.currentScore, 0)
        XCTAssertEqual(try store.load()?.bestScore, 8)
        XCTAssertEqual(try store.load()?.selectedSize, .fiveByFive)
    }

    func testCoordinatorStartsDeterministicDailyChallengeAndPreservesBestScore() throws {
        let store = InMemoryGameStateStore()
        var initialSeed = SeededGenerator(seed: 555)
        let initialSession = GameSession(size: .fourByFour, bestScore: 256, generator: &initialSeed)
        try store.save(initialSession)

        let date = Date(timeIntervalSince1970: 1_797_811_200)
        let first = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 1))
        first.startDailyChallenge(date: date, size: .fourByFour)

        let expectedSeed = DailyChallengeSeed(date: date)
        XCTAssertEqual(first.activeDailyDateIdentifier, expectedSeed.dateIdentifier)
        XCTAssertEqual(first.currentSession.bestScore, 256)
        XCTAssertEqual(try store.load()?.board, first.currentSession.board)

        let secondStore = InMemoryGameStateStore()
        let second = PuzzleGameCoordinator(store: secondStore, generator: SeededGenerator(seed: 999))
        second.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertEqual(first.currentSession.board, second.currentSession.board)
    }

    func testCoordinatorHandlesSwipeQueueDrainAndClearsQueueOnUndo() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            maxQueueCapacity: 3,
            swipeMapper: SwipeGestureMapper(minimumDistance: 24, axisDominanceRatio: 1.2),
            generator: SeededGenerator(seed: 666)
        )

        XCTAssertNil(coordinator.submitSwipe(SwipeVector(dx: 5, dy: 5)))
        _ = coordinator.submitSwipe(SwipeVector(dx: -80, dy: 0))
        XCTAssertEqual(coordinator.submitSwipe(SwipeVector(dx: 80, dy: 0)), .queued(depth: 1))

        XCTAssertTrue(coordinator.undo())
        XCTAssertTrue(coordinator.controller.pendingDirections.isEmpty)
        XCTAssertEqual(coordinator.currentSession.board, board)

        _ = coordinator.submit(.left)
        _ = coordinator.submit(.right)
        _ = coordinator.submit(.down)
        let flushed = coordinator.flushAll()
        XCTAssertFalse(flushed.isEmpty)
        XCTAssertTrue(coordinator.controller.pendingDirections.isEmpty)
        XCTAssertEqual(try store.load(), coordinator.currentSession)
    }
}
