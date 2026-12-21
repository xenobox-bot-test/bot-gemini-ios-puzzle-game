import Foundation
import XCTest
@testable import PuzzleGameCore

final class PersistenceAndDailySeedTests: XCTestCase {
    func testInMemoryStoreRoundTripsSessionIncludingUndoSnapshot() throws {
        let store = InMemoryGameStateStore()
        let initialBoard = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var session = GameSession(board: initialBoard, bestScore: 0)
        _ = session.applyMoveWithoutSpawn(.left)

        try store.save(session)
        var restored = try XCTUnwrap(store.load())

        XCTAssertEqual(restored, session)
        XCTAssertTrue(restored.canUndo)
        XCTAssertTrue(restored.undo())
        XCTAssertEqual(restored.board, initialBoard)
        XCTAssertEqual(restored.currentScore, 0)
        XCTAssertEqual(restored.bestScore, 4)
    }

    func testFileStoreSavesLoadsAndClearsAtomically() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-store-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("state.json")
        let store = FileGameStateStore(fileURL: fileURL)

        XCTAssertNil(try store.load())

        var generator = SeededGenerator(seed: 314)
        let session = GameSession(size: .fiveByFive, bestScore: 128, generator: &generator)
        try store.save(session)

        let restored = try XCTUnwrap(store.load())
        XCTAssertEqual(restored, session)

        try store.clear()
        XCTAssertNil(try store.load())
    }

    func testEmptyStoreReturnsNil() throws {
        let store = InMemoryGameStateStore()
        XCTAssertNil(try store.load())
    }

    func testCorruptedJSONThrowsCorruptedDataError() throws {
        let store = InMemoryGameStateStore()
        store.storeRawData(Data("{invalid-json".utf8))

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .corruptedData)
        }
    }

    func testUnsupportedSchemaVersionThrowsError() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(size: 4)
        let payload = PersistedGameState(
            schemaVersion: 99,
            board: board,
            bestScore: 0,
            previousSnapshot: nil,
            selectedSize: .fourByFour
        )
        store.storeRawData(try JSONEncoder().encode(payload))

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .unsupportedSchemaVersion(99))
        }
    }

    func testNegativeScoresThrowValidationErrors() {
        let negativeBoard = GameBoard(size: 4, targetValue: 2048)
        let invalidBoard = GameBoard(cells: negativeBoard.cells, targetValue: 2048, score: -5)
        let invalidScorePayload = PersistedGameState(
            board: invalidBoard,
            bestScore: 10,
            previousSnapshot: nil,
            selectedSize: .fourByFour
        )

        XCTAssertThrowsError(try invalidScorePayload.validate()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .invalidScore(-5))
        }

        let validBoard = GameBoard(size: 4)
        let invalidBestPayload = PersistedGameState(
            board: validBoard,
            bestScore: -1,
            previousSnapshot: nil,
            selectedSize: .fourByFour
        )

        XCTAssertThrowsError(try invalidBestPayload.validate()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .invalidBestScore(-1))
        }
    }

    func testInvalidBoardSizeMismatchThrowsError() {
        let threeByThree = GameBoard(size: 3)
        let payload = PersistedGameState(
            board: threeByThree,
            bestScore: 0,
            previousSnapshot: nil,
            selectedSize: .fourByFour
        )

        XCTAssertThrowsError(try payload.validate()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .invalidBoardSize(3))
        }
    }

    func testDailyChallengeSeedMatchesAcrossSameUTCDateAndDiffersAcrossDays() {
        let morningUTC = Date(timeIntervalSince1970: 1_797_811_200)
        let eveningUTC = morningUTC.addingTimeInterval(20 * 3600)
        let nextDayUTC = morningUTC.addingTimeInterval(24 * 3600)

        let firstSeed = DailyChallengeSeed(date: morningUTC)
        let secondSeed = DailyChallengeSeed(date: eveningUTC)
        let nextDaySeed = DailyChallengeSeed(date: nextDayUTC)

        XCTAssertEqual(firstSeed.dateIdentifier, secondSeed.dateIdentifier)
        XCTAssertEqual(firstSeed.seedValue, secondSeed.seedValue)
        XCTAssertNotEqual(firstSeed.dateIdentifier, nextDaySeed.dateIdentifier)
        XCTAssertNotEqual(firstSeed.seedValue, nextDaySeed.seedValue)

        let firstSession = GameSession.startingDailyChallenge(date: morningUTC)
        let secondSession = GameSession.startingDailyChallenge(date: eveningUTC)
        let nextDaySession = GameSession.startingDailyChallenge(date: nextDayUTC)

        XCTAssertEqual(firstSession, secondSession)
        XCTAssertNotEqual(firstSession.board, nextDaySession.board)
    }
}
