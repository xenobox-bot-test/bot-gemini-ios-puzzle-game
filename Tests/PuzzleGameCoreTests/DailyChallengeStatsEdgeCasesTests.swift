import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeStatsEdgeCasesTests: XCTestCase {
    func testOutOfOrderCompletionsComputeAccurateStreaks() {
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 21), score: 400, highestTile: 128)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 18), score: 200, highestTile: 64)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 20), score: 300, highestTile: 64)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 17), score: 100, highestTile: 32)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 16), score: 150, highestTile: 32)

        XCTAssertEqual(stats.totalCompletedDays, 5)
        XCTAssertEqual(stats.currentStreak, 2)
        XCTAssertEqual(stats.longestStreak, 3)
        XCTAssertEqual(stats.highestDailyScore, 400)
    }

    func testNegativeScoreAndTileAreClampedToZero() {
        var stats = DailyChallengeStats()
        let seed = DailyChallengeSeed(year: 2026, month: 12, day: 22)
        stats.recordCompletion(for: seed, score: -50, highestTile: -8)

        XCTAssertEqual(
            stats.completion(for: seed),
            DailyChallengeCompletion(dateIdentifier: "2026-12-22", bestScore: 0, highestTile: 0)
        )
        XCTAssertEqual(stats.highestDailyScore, 0)
    }

    func testActiveStreakHandlesEmptyStatsAndMonthBoundary() {
        let empty = DailyChallengeStats()
        XCTAssertEqual(empty.activeStreak(asOf: DailyChallengeSeed(year: 2026, month: 12, day: 22)), 0)
        XCTAssertEqual(empty.totalCompletedDays, 0)
        XCTAssertEqual(empty.highestDailyScore, 0)

        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 31), score: 600, highestTile: 128)
        XCTAssertEqual(stats.activeStreak(asOf: DailyChallengeSeed(year: 2027, month: 1, day: 1)), 1)
        XCTAssertEqual(stats.activeStreak(asOf: DailyChallengeSeed(year: 2027, month: 1, day: 2)), 0)
    }

    func testFileStoreRejectsEmptyFileAndSchemaVersionZero() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daily-stats-edge-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("stats.json")
        let store = FileDailyChallengeStatsStore(fileURL: fileURL)

        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try Data().write(to: fileURL)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeStatsPersistenceError, .corruptedData)
        }

        let invalidSchemaPayload = PersistedDailyChallengeStats(schemaVersion: 0, stats: DailyChallengeStats())
        try JSONEncoder().encode(invalidSchemaPayload).write(to: fileURL)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? DailyChallengeStatsPersistenceError, .unsupportedSchemaVersion(0))
        }
    }

    func testClearOnMissingFileDoesNotThrow() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daily-stats-clear-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("missing.json")
        let store = FileDailyChallengeStatsStore(fileURL: fileURL)
        XCTAssertNoThrow(try store.clear())
    }
}
