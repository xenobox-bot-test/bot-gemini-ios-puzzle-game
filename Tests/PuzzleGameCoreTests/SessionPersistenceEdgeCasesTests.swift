import Foundation
import XCTest
@testable import PuzzleGameCore

final class SessionPersistenceEdgeCasesTests: XCTestCase {
    func testFiveByFiveBoardRoundTripsThroughFileStore() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-5x5-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("five.json")
        let store = FileGameStateStore(fileURL: fileURL)

        var generator = SeededGenerator(seed: 555)
        var session = GameSession(size: .fiveByFive, targetValue: 2048, bestScore: 40, generator: &generator)
        _ = session.applyMove(.left, generator: &generator)
        _ = session.applyMove(.up, generator: &generator)

        try store.save(session)
        let restored = try XCTUnwrap(store.load())

        XCTAssertEqual(restored.selectedSize, .fiveByFive)
        XCTAssertEqual(restored.board.size, 5)
        XCTAssertEqual(restored.board, session.board)
        XCTAssertEqual(restored.bestScore, session.bestScore)
    }

    func testSavingAfterUndoClearsSnapshotAndKeepsBestScoreOnReload() throws {
        let store = InMemoryGameStateStore()
        let startingBoard = GameBoard(cells: [
            [8, 8, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var session = GameSession(board: startingBoard, bestScore: 0)
        _ = session.applyMoveWithoutSpawn(.left)
        XCTAssertEqual(session.bestScore, 16)
        XCTAssertTrue(session.undo())
        XCTAssertFalse(session.canUndo)

        try store.save(session)
        let restored = try XCTUnwrap(store.load())

        XCTAssertFalse(restored.canUndo)
        XCTAssertNil(restored.previousSnapshot)
        XCTAssertEqual(restored.board, startingBoard)
        XCTAssertEqual(restored.currentScore, 0)
        XCTAssertEqual(restored.bestScore, 16)
    }

    func testRapidMultiMoveSequenceMaintainsScoreBestAndStatusConsistency() {
        var generator = SeededGenerator(seed: 1337)
        var session = GameSession(size: .fourByFour, targetValue: 2048, bestScore: 0, generator: &generator)
        let directions: [MoveDirection] = [.left, .up, .right, .down]
        var highestObservedScore = 0

        for step in 0..<40 {
            let direction = directions[step % directions.count]
            let previousScore = session.currentScore
            let outcome = session.applyMove(direction, generator: &generator)

            XCTAssertEqual(session.currentScore, previousScore + outcome.scoreGained)
            highestObservedScore = max(highestObservedScore, session.currentScore)
            XCTAssertEqual(session.bestScore, highestObservedScore)

            if session.board.status == .lost {
                XCTAssertFalse(session.board.canMove())
                break
            }
        }

        XCTAssertGreaterThanOrEqual(session.bestScore, session.currentScore)
    }

    func testFileStoreOverwriteReplacesPreviousStateAndClearIsIdempotent() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-overwrite-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("state.json")
        let store = FileGameStateStore(fileURL: fileURL)

        var firstGenerator = SeededGenerator(seed: 10)
        let firstSession = GameSession(size: .fourByFour, bestScore: 20, generator: &firstGenerator)
        try store.save(firstSession)

        var secondGenerator = SeededGenerator(seed: 20)
        let secondSession = GameSession(size: .fiveByFive, bestScore: 200, generator: &secondGenerator)
        try store.save(secondSession)

        let loaded = try XCTUnwrap(store.load())
        XCTAssertEqual(loaded, secondSession)

        try store.clear()
        try store.clear()
        XCTAssertNil(try store.load())
    }

    func testFileStoreThrowsCorruptedDataForMalformedDiskContent() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-corrupt-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let fileURL = tempDir.appendingPathComponent("state.json")
        try Data("not-valid-json".utf8).write(to: fileURL)

        let store = FileGameStateStore(fileURL: fileURL)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .corruptedData)
        }
    }

    func testValidationRejectsInvalidUndoSnapshotScoreAndSize() {
        let validBoard = GameBoard(size: 4)
        let negativeSnapshotBoard = GameBoard(cells: validBoard.cells, targetValue: 2048, score: -10)
        let negativeSnapshot = GameSessionSnapshot(board: negativeSnapshotBoard, bestScore: 0)
        let negativePayload = PersistedGameState(
            board: validBoard,
            bestScore: 0,
            previousSnapshot: negativeSnapshot,
            selectedSize: .fourByFour
        )

        XCTAssertThrowsError(try negativePayload.validate()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .invalidScore(-10))
        }

        let mismatchedSnapshot = GameSessionSnapshot(board: GameBoard(size: 5), bestScore: 0)
        let sizeMismatchPayload = PersistedGameState(
            board: validBoard,
            bestScore: 0,
            previousSnapshot: mismatchedSnapshot,
            selectedSize: .fourByFour
        )

        XCTAssertThrowsError(try sizeMismatchPayload.validate()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .invalidBoardSize(5))
        }
    }
}
