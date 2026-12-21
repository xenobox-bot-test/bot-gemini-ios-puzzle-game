import Foundation
import XCTest
@testable import PuzzleGameCore

final class DailyChallengeStatsTests: XCTestCase {
    func testConsecutiveDaysBuildCurrentAndLongestStreak() {
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 18), score: 320, highestTile: 64)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 19), score: 540, highestTile: 128)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 20), score: 1024, highestTile: 256)

        XCTAssertEqual(stats.totalCompletedDays, 3)
        XCTAssertEqual(stats.currentStreak, 3)
        XCTAssertEqual(stats.longestStreak, 3)
        XCTAssertEqual(stats.highestDailyScore, 1024)
        XCTAssertTrue(stats.isCompleted(for: DailyChallengeSeed(year: 2026, month: 12, day: 19)))
    }

    func testGapResetsCurrentStreakWhilePreservingLongestStreak() {
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 10), score: 100, highestTile: 32)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 11), score: 200, highestTile: 64)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 12), score: 300, highestTile: 64)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 14), score: 450, highestTile: 128)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 15), score: 600, highestTile: 128)

        XCTAssertEqual(stats.totalCompletedDays, 5)
        XCTAssertEqual(stats.currentStreak, 2)
        XCTAssertEqual(stats.longestStreak, 3)
        XCTAssertEqual(stats.highestDailyScore, 600)
    }

    func testDuplicateDayUpdatesBestScoreAndHighestTileWithoutInflatingStreak() {
        var stats = DailyChallengeStats()
        let seed = DailyChallengeSeed(year: 2026, month: 12, day: 21)
        stats.recordCompletion(for: seed, score: 400, highestTile: 128)
        stats.recordCompletion(for: seed, score: 250, highestTile: 256)
        stats.recordCompletion(for: seed, score: 900, highestTile: 64)

        XCTAssertEqual(stats.totalCompletedDays, 1)
        XCTAssertEqual(stats.currentStreak, 1)
        XCTAssertEqual(stats.longestStreak, 1)
        XCTAssertEqual(
            stats.completion(for: seed),
            DailyChallengeCompletion(dateIdentifier: "2026-12-21", bestScore: 900, highestTile: 256)
        )
    }

    func testActiveStreakAndCodableRoundTrip() throws {
        var stats = DailyChallengeStats()
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 20), score: 500, highestTile: 128)
        stats.recordCompletion(for: DailyChallengeSeed(year: 2026, month: 12, day: 21), score: 800, highestTile: 256)

        XCTAssertEqual(stats.activeStreak(asOf: DailyChallengeSeed(year: 2026, month: 12, day: 21)), 2)
        XCTAssertEqual(stats.activeStreak(asOf: DailyChallengeSeed(year: 2026, month: 12, day: 22)), 2)
        XCTAssertEqual(stats.activeStreak(asOf: DailyChallengeSeed(year: 2026, month: 12, day: 23)), 0)

        let data = try JSONEncoder().encode(stats)
        let decoded = try JSONDecoder().decode(DailyChallengeStats.self, from: data)
        XCTAssertEqual(decoded, stats)
    }
}
