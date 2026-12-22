import Foundation
import XCTest
@testable import PuzzleGameCore

private final class GenericFailingDailyStatsStore: DailyChallengeStatsStore {
    let error: Error
    var saved: DailyChallengeStats?

    init(error: Error) {
        self.error = error
    }

    func save(_ stats: DailyChallengeStats) throws {
        saved = stats
    }

    func load() throws -> DailyChallengeStats? {
        throw error
    }

    func clear() throws {
        saved = nil
    }
}

final class DailyChallengeStatsControllerEdgeCasesTests: XCTestCase {
    func testDuplicateSameDayRecordsRetainMaxScoreAndTile() throws {
        let store = InMemoryDailyChallengeStatsStore()
        let controller = DailyChallengeStatsController(store: store)
        let day = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))

        controller.recordCompletion(for: day, score: 1000, highestTile: 128)
        controller.recordCompletion(for: day, score: 400, highestTile: 64)
        controller.recordCompletion(for: day, score: 1800, highestTile: 256)

        let summary = controller.badgeSummary(asOf: day)
        XCTAssertEqual(summary.totalCompletedDays, 1)
        XCTAssertEqual(summary.activeStreak, 1)
        XCTAssertEqual(summary.highestDailyScore, 1800)
        XCTAssertEqual(controller.stats.completion(for: day)?.highestTile, 256)
        XCTAssertEqual(try store.load()?.totalCompletedDays, 1)
    }

    func testNonDailyGameOverDoesNotRecordDailyStats() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [512, 1024, 2, 4],
            [8, 16, 32, 0]
        ])
        try gameStore.save(GameSession(board: board))

        let statsStore = InMemoryDailyChallengeStatsStore()
        let statsController = DailyChallengeStatsController(store: statsStore)
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            generator: SeededGenerator(seed: 1901),
            dailyStatsController: statsController
        )

        _ = coordinator.submit(.right)
        XCTAssertFalse(coordinator.currentSession.board.canMove())
        XCTAssertEqual(statsController.stats.totalCompletedDays, 0)
        XCTAssertNil(try statsStore.load())
    }

    func testChangeBoardSizeClearsActiveDailySeedAndIdentifier() {
        let gameStore = InMemoryGameStateStore()
        let statsController = DailyChallengeStatsController(store: InMemoryDailyChallengeStatsStore())
        let coordinator = PuzzleGameCoordinator(
            store: gameStore,
            generator: SeededGenerator(seed: 1902),
            dailyStatsController: statsController
        )

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        coordinator.startDailyChallenge(date: date, size: .fourByFour)
        XCTAssertNotNil(coordinator.activeDailySeed)
        XCTAssertNotNil(coordinator.activeDailyDateIdentifier)

        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertNil(coordinator.activeDailySeed)
        XCTAssertNil(coordinator.activeDailyDateIdentifier)
    }

    func testGenericLoadErrorMapsToCorruptedDataFallback() {
        let store = GenericFailingDailyStatsStore(error: NSError(domain: "DailyStatsTest", code: 99))
        let controller = DailyChallengeStatsController(store: store)
        XCTAssertEqual(controller.lastRestoreError, .corruptedData)
        XCTAssertEqual(controller.stats.totalCompletedDays, 0)
        XCTAssertNil(controller.lastSaveError)
    }

    func testFileBackedStorePersistsAcrossControllerRecreationAndClearsOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daily-stats-ctrl-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("daily-stats.json")
        let store = FileDailyChallengeStatsStore(fileURL: fileURL)
        let first = DailyChallengeStatsController(store: store)
        let day = DailyChallengeSeed(date: Date(timeIntervalSince1970: 1_797_897_600))
        first.recordCompletion(for: day, score: 2100, highestTile: 256)

        let second = DailyChallengeStatsController(store: FileDailyChallengeStatsStore(fileURL: fileURL))
        XCTAssertNil(second.lastRestoreError)
        XCTAssertEqual(second.badgeSummary(asOf: day).highestDailyScore, 2100)
        XCTAssertEqual(second.badgeSummary(asOf: day).activeStreak, 1)

        second.reset()
        XCTAssertNil(second.lastSaveError)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }
}
