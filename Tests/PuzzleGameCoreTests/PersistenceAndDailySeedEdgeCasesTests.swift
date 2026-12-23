import Foundation
import XCTest
@testable import PuzzleGameCore

final class PersistenceAndDailySeedEdgeCasesTests: XCTestCase {
    func testFileStoreClearWhenMissingIsIdempotent() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-store-edge-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("missing.json")
        let store = FileGameStateStore(fileURL: fileURL)

        XCTAssertNoThrow(try store.clear())
        XCTAssertNil(try store.load())
    }

    func testFileStoreOverwritesPreviousSessionAtomically() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-store-edge-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("state.json")
        let store = FileGameStateStore(fileURL: fileURL)

        var firstGenerator = SeededGenerator(seed: 101)
        let firstSession = GameSession(size: .fourByFour, bestScore: 32, generator: &firstGenerator)
        try store.save(firstSession)

        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var secondSession = GameSession(board: board, bestScore: 64)
        _ = secondSession.applyMoveWithoutSpawn(.left)
        try store.save(secondSession)

        let restored = try XCTUnwrap(store.load())
        XCTAssertEqual(restored, secondSession)
        XCTAssertTrue(restored.canUndo)
    }

    func testFileStoreCorruptedDataThrowsCorruptedDataError() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-store-edge-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let fileURL = tempDir.appendingPathComponent("state.json")
        try Data("not-valid-json".utf8).write(to: fileURL)

        let store = FileGameStateStore(fileURL: fileURL)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .corruptedData)
        }
    }

    func testInMemoryStoreClearRemovesSavedSession() throws {
        let store = InMemoryGameStateStore()
        var generator = SeededGenerator(seed: 202)
        let session = GameSession(size: .fourByFour, bestScore: 16, generator: &generator)

        try store.save(session)
        XCTAssertNotNil(try store.load())

        try store.clear()
        XCTAssertNil(try store.load())
        XCTAssertNoThrow(try store.clear())
    }

    func testInMemoryStoreRoundTripsAllBoardSizeOptions() throws {
        let store = InMemoryGameStateStore()
        for size in BoardSizeOption.allCases {
            var generator = SeededGenerator(seed: UInt64(size.rawValue + 10))
            let session = GameSession(size: size, bestScore: size.rawValue * 8, generator: &generator)
            try store.save(session)
            let restored = try XCTUnwrap(store.load())
            XCTAssertEqual(restored, session)
            XCTAssertEqual(restored.selectedSize, size)
        }
    }

    func testDailyChallengeSeedUTCMidnightBoundary() {
        let startOfDay = Date(timeIntervalSince1970: 1_797_811_200)
        let endOfDay = startOfDay.addingTimeInterval(86_399)
        let nextMidnight = startOfDay.addingTimeInterval(86_400)

        let startSeed = DailyChallengeSeed(date: startOfDay)
        let endSeed = DailyChallengeSeed(date: endOfDay)
        let nextSeed = DailyChallengeSeed(date: nextMidnight)

        XCTAssertEqual(startSeed.dateIdentifier, endSeed.dateIdentifier)
        XCTAssertEqual(startSeed.seedValue, endSeed.seedValue)
        XCTAssertNotEqual(endSeed.dateIdentifier, nextSeed.dateIdentifier)
        XCTAssertNotEqual(endSeed.seedValue, nextSeed.seedValue)
    }
}
