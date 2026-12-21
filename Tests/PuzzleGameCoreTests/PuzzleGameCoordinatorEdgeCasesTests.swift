import Foundation
import XCTest
@testable import PuzzleGameCore

private final class FaultyGameStateStore: GameStateStore {
    enum SimulatedError: Error, Equatable {
        case writeFailed
    }

    var shouldFailSave = false
    private let backingStore = InMemoryGameStateStore()

    func save(_ session: GameSession) throws {
        if shouldFailSave {
            throw SimulatedError.writeFailed
        }
        try backingStore.save(session)
    }

    func load() throws -> GameSession? {
        try backingStore.load()
    }

    func clear() throws {
        try backingStore.clear()
    }
}

final class PuzzleGameCoordinatorEdgeCasesTests: XCTestCase {
    func testSaveFailureRetainsStateRecordsErrorAndRecoversOnNextSave() throws {
        let store = FaultyGameStateStore()
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 71))
        store.shouldFailSave = true

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.currentSession.currentScore, 8)
        XCTAssertNotNil(coordinator.lastSaveError)
        XCTAssertEqual(try store.load()?.currentScore, 0)

        store.shouldFailSave = false
        coordinator.startNewGame()
        XCTAssertNil(coordinator.lastSaveError)
        XCTAssertEqual(try store.load()?.bestScore, 8)
        XCTAssertEqual(try store.load()?.currentScore, 0)
    }

    func testFallbackAfterCorruptedDataPersistsCleanlyForNextLaunch() throws {
        let store = InMemoryGameStateStore()
        store.storeRawData(Data("not-json".utf8))

        let first = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 72)
        )
        XCTAssertEqual(first.lastRestoreError, .corruptedData)

        first.startNewGame()
        XCTAssertNil(first.lastSaveError)

        let second = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 73)
        )
        XCTAssertNil(second.lastRestoreError)
        XCTAssertEqual(second.currentSession, first.currentSession)
    }

    func testResizeAndResetDuringAnimationClearQueueAndDailyIdentifier() throws {
        let store = InMemoryGameStateStore()
        let date = Date(timeIntervalSince1970: 1_797_811_200)
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 74))

        coordinator.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertNotNil(coordinator.activeDailyDateIdentifier)

        _ = coordinator.submit(.left)
        _ = coordinator.submit(.right)
        _ = coordinator.submit(.down)
        coordinator.changeBoardSize(.fiveByFive)

        XCTAssertNil(coordinator.activeDailyDateIdentifier)
        XCTAssertTrue(coordinator.controller.pendingDirections.isEmpty)
        XCTAssertFalse(coordinator.controller.isAnimating)
        XCTAssertEqual(try store.load()?.selectedSize, .fiveByFive)

        coordinator.startDailyChallenge(date: date, size: .fiveByFive)
        _ = coordinator.submit(.up)
        _ = coordinator.submit(.right)
        coordinator.startNewGame()

        XCTAssertNil(coordinator.activeDailyDateIdentifier)
        XCTAssertTrue(coordinator.controller.pendingDirections.isEmpty)
        XCTAssertFalse(coordinator.controller.isAnimating)
    }

    func testFinishAnimationAndAdvancePersistsExecutedQueuedMove() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 75))
        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.submit(.right), .queued(depth: 1))

        let advanced = coordinator.finishAnimationAndAdvance()
        guard case .executed(let outcome, _) = advanced else {
            return XCTFail("Expected queued move to execute")
        }
        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(try store.load(), coordinator.currentSession)
    }

    func testStartingDailyChallengeClearsPendingQueueAndPreservesBestScore() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [16, 16, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 76))
        _ = coordinator.submit(.left)
        _ = coordinator.submit(.down)
        XCTAssertEqual(coordinator.currentSession.bestScore, 32)
        XCTAssertEqual(coordinator.controller.pendingDirections.count, 1)

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        coordinator.startDailyChallenge(date: date, size: .fourByFour)

        XCTAssertTrue(coordinator.controller.pendingDirections.isEmpty)
        XCTAssertFalse(coordinator.controller.isAnimating)
        XCTAssertEqual(coordinator.currentSession.bestScore, 32)
        XCTAssertEqual(try store.load()?.bestScore, 32)
    }
}
