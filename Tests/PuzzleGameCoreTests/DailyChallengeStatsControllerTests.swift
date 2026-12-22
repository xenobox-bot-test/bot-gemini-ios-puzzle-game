import Foundation
import XCTest
@testable import PuzzleGameCore

private final class FailingDailyChallengeStatsStore: DailyChallengeStatsStore {
    var shouldFailSave: Bool
    var restoreError: DailyChallengeStatsPersistenceError?
    var saved: DailyChallengeStats?

    init(shouldFailSave: Bool = false, restoreError: DailyChallengeStatsPersistenceError? = nil) {
        self.shouldFailSave = shouldFailSave
        self.restoreError = restoreError
    }

    func save(_ stats: DailyChallengeStats) throws {
        if shouldFailSave {
            throw NSError(domain: "FailingDailyChallengeStatsStore", code: 1)
        }
        saved = stats
    }

    func load() throws -> DailyChallengeStats? {
        if let restoreError {
            throw restoreError
        }
        return saved
    }

    func clear() throws {
        saved = nil
    }
}

final class DailyChallengeStatsControllerTests: XCTestCase {
    func testControllerRestoresRecordsAndResetsBadgeSummary() throws {
        let store = InMemoryDailyChallengeStatsStore()
        let day1 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_811_200))
        let day2 = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))

        var seedStats = DailyChallengeStats()
        seedStats.recordCompletion(for: day1, score: 1000, highestTile: 128)
        try store.save(seedStats)

        let controller = DailyChallengeStatsController(store: store)
        XCTAssertNil(controller.lastRestoreError)
        XCTAssertEqual(controller.badgeSummary(asOf: day1).activeStreak, 1)

        controller.recordCompletion(for: day2, score: 2500, highestTile: 256)
        let summary = controller.badgeSummary(asOf: day2)
        XCTAssertEqual(summary.activeStreak, 2)
        XCTAssertEqual(summary.totalCompletedDays, 2)
        XCTAssertEqual(summary.highestDailyScore, 2500)
        XCTAssertTrue(summary.isCompletedToday)
        XCTAssertEqual(try store.load()?.currentStreak, 2)

        controller.reset()
        XCTAssertEqual(controller.badgeSummary(asOf: day2).activeStreak, 0)
        XCTAssertNil(try store.load())
    }

    func testControllerFallsBackOnCorruptedStoreAndTracksSaveError() {
        let store = FailingDailyChallengeStatsStore(shouldFailSave: false, restoreError: .corruptedData)
        let controller = DailyChallengeStatsController(store: store)
        XCTAssertEqual(controller.lastRestoreError, .corruptedData)
        XCTAssertEqual(controller.stats.totalCompletedDays, 0)

        let day = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        store.shouldFailSave = true
        controller.recordCompletion(for: day, score: 600, highestTile: 64)
        XCTAssertNotNil(controller.lastSaveError)
        XCTAssertEqual(controller.stats.totalCompletedDays, 1)

        store.shouldFailSave = false
        controller.recordCompletion(for: day, score: 900, highestTile: 128)
        XCTAssertNil(controller.lastSaveError)
        XCTAssertEqual(controller.stats.highestDailyScore, 900)
    }

    func testCoordinatorTracksActiveDailySeedAndClearsOnNewGame() {
        let gameStore = InMemoryGameStateStore()
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            generator: SeededGenerator(seed: 1801),
            dailyStatsController: statsController
        )

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        let expectedSeed = DailyChallengeSeed(date: date)
        coordinator.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertEqual(coordinator.activeDailySeed, expectedSeed)
        XCTAssertEqual(coordinator.activeDailyDateIdentifier, expectedSeed.dateIdentifier)

        coordinator.startNewGame()
        XCTAssertNil(coordinator.activeDailySeed)
        XCTAssertNil(coordinator.activeDailyDateIdentifier)
    }
}
