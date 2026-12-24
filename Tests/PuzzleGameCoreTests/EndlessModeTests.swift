import Foundation
import XCTest
@testable import PuzzleGameCore

final class EndlessModeTests: XCTestCase {
    func testContinuePlayingEndlessAllowedOnlyWhenWonWithAvailableMove() {
        var playing = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertFalse(playing.canContinueEndless)
        XCTAssertFalse(playing.continuePlayingEndless())
        XCTAssertFalse(playing.isEndlessMode)

        var stuckWin = GameBoard(cells: [
            [2048, 2, 4, 8],
            [16, 32, 64, 128],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ])
        XCTAssertEqual(stuckWin.status, .won)
        XCTAssertFalse(stuckWin.canContinueEndless)
        XCTAssertFalse(stuckWin.continuePlayingEndless())
    }

    func testContinuePlayingEndlessStaysPlayingPastTargetUntilNoMovesRemain() {
        var board = GameBoard(cells: [
            [2048, 2048, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertEqual(board.status, .won)
        XCTAssertTrue(board.canContinueEndless)
        XCTAssertTrue(board.continuePlayingEndless())
        XCTAssertTrue(board.isEndlessMode)
        XCTAssertEqual(board.status, .playing)
        XCTAssertFalse(board.continuePlayingEndless())

        var generator = SeededGenerator(seed: 7)
        let outcome = board.move(.left, generator: &generator)
        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(board.highestTile(), 4096)
        XCTAssertEqual(board.status, .playing)

        let fullEndless = GameBoard(cells: [
            [2048, 2, 4, 8],
            [16, 32, 64, 128],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ], isEndlessMode: true)
        XCTAssertEqual(fullEndless.status, .lost)
    }

    func testLegacyBoardJSONWithoutIsEndlessModeDecodesAsFalse() throws {
        let legacyJSON = "{\"size\":4,\"targetValue\":2048,\"cells\":[[2,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0]],\"score\":0,\"status\":\"playing\"}"
        let board = try JSONDecoder().decode(GameBoard.self, from: Data(legacyJSON.utf8))
        XCTAssertFalse(board.isEndlessMode)
        XCTAssertEqual(board.status, .playing)
    }

    func testCoordinatorPersistsEndlessModeAcrossRestart() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let first = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 12))
        XCTAssertTrue(first.canContinueEndless)
        XCTAssertTrue(first.continuePlayingEndless())
        XCTAssertFalse(first.canContinueEndless)
        XCTAssertTrue(first.isBoardPlaying)

        let restarted = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 13))
        XCTAssertTrue(restarted.currentSession.board.isEndlessMode)
        XCTAssertTrue(restarted.isBoardPlaying)
        XCTAssertFalse(restarted.canContinueEndless)
    }

    func testFailedContinuePlayingEndlessPreservesQueuedInputsAndAnimationState() {
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board, bestScore: 0))
        var generator = SeededGenerator(seed: 5)

        _ = controller.submit(.left, generator: &generator)
        XCTAssertTrue(controller.isAnimating)
        _ = controller.submit(.right, generator: &generator)
        XCTAssertEqual(controller.pendingDirections, [.right])

        XCTAssertFalse(controller.continuePlayingEndless())
        XCTAssertTrue(controller.isAnimating)
        XCTAssertEqual(controller.pendingDirections, [.right])
    }

    func testNewGameSizeChangeAndDailyChallengeResetEndlessMode() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 21))
        XCTAssertTrue(coordinator.continuePlayingEndless())
        XCTAssertTrue(coordinator.currentSession.board.isEndlessMode)

        coordinator.startNewGame()
        XCTAssertFalse(coordinator.currentSession.board.isEndlessMode)

        try? store.save(GameSession(board: wonBoard, bestScore: 2048))
        let second = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 22))
        XCTAssertTrue(second.continuePlayingEndless())
        second.changeBoardSize(.fiveByFive)
        XCTAssertFalse(second.currentSession.board.isEndlessMode)

        try? store.save(GameSession(board: wonBoard, bestScore: 2048))
        let third = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 23))
        XCTAssertTrue(third.continuePlayingEndless())
        third.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertFalse(third.currentSession.board.isEndlessMode)
    }

    func testUndoAfterEnteringEndlessModeRestoresPreWinPlayingState() {
        let store = InMemoryGameStateStore()
        let preWinBoard = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try? store.save(GameSession(board: preWinBoard, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 33))
        _ = coordinator.submit(.left)
        XCTAssertTrue(coordinator.isBoardWon)
        XCTAssertTrue(coordinator.continuePlayingEndless())
        XCTAssertTrue(coordinator.currentSession.board.isEndlessMode)

        XCTAssertTrue(coordinator.undo())
        XCTAssertFalse(coordinator.currentSession.board.isEndlessMode)
        XCTAssertTrue(coordinator.isBoardPlaying)
    }
}
