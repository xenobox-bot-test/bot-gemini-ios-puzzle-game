import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeStatsPersistenceTests: XCTestCase {
    func testInMemoryStoreRoundTripAndClear() throws {
        let store = InMemoryDailyChallengeStatsStore()
        XCTAssertNil(try store.load())

        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 20), score: 512, highestTile: 128)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 21), score: 1024, highestTile: 256)

        try store.save(stats)
        XCTAssertEqual(try store.load(), stats)

        try store.clear()
        XCTAssertNil(try store.load())
    }

    func testInMemoryStoreRejectsCorruptedDataAndUnsupportedSchema() throws {
        let store = InMemoryDailyChallengeStatsStore()
        store.storeRawData(Data("not-json".utf8))
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeStatsPersistenceError, .corruptedData)
        }

        let futurePayload = PersistedDailyChallengeStats(schemaVersion: 99, stats: DailyChallengeStats())
        store.storeRawData(try JSONEncoder().encode(futurePayload))
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeStatsPersistenceError, .unsupportedSchemaVersion(99))
        }
    }

    func testFileStorePersistsAcrossInstancesAndClearRemovesFile() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daily-stats-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("nested/stats.json")
        let writer = FileDailyChallengeStatsStore(fileURL: fileURL)
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 21), score: 2048, highestTile: 512)

        try writer.save(stats)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))

        let reader = FileDailyChallengeStatsStore(fileURL: fileURL)
        XCTAssertEqual(try reader.load(), stats)

        try reader.clear()
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertNil(try reader.load())
    }

    func testFileStoreReturnsNilWhenMissingAndThrowsCorruptedDataOnInvalidJSON() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daily-stats-missing-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("stats.json")
        let store = FileDailyChallengeStatsStore(fileURL: fileURL)
        XCTAssertNil(try store.load())

        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try Data("{broken".utf8).write(to: fileURL)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeStatsPersistenceError, .corruptedData)
        }
    }
}
