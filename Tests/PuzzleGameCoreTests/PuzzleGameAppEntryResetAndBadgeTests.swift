import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppEntryResetAndBadgeTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScenePropagatesDailyBadgeSummaryAndResetsPlayerProgress() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PuzzleGameAppEntryResetAndBadgeTests.\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "PuzzleGameAppEntryResetAndBadgeTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let gameStore = FileGameStateStore(fileURL: tempDir.appendingPathComponent("game-state.json"))
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try gameStore.save(GameSession(board: wonBoard, bestScore: 2048))

        let dailyDate = Date(timeIntervalSince1970: 1_700_000_000)
        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 121),
            userDefaults: defaults
        )
        let scene = PuzzleGameAppScene(assembly: assembly, dailyReferenceDate: dailyDate)

        XCTAssertEqual(assembly.achievementSnapshot.unlockedCount, 3)
        XCTAssertEqual(assembly.statisticsSnapshot.totalGamesPlayed, 1)

        assembly.gameViewModel.startDailyChallenge(date: dailyDate, size: .fourByFour)
        XCTAssertNotNil(scene.dailyBadgeSummary)

        scene.resetAllPlayerProgress()
        XCTAssertEqual(assembly.achievementSnapshot.unlockedCount, 0)
        XCTAssertTrue(assembly.gameViewModel.recentlyUnlockedAchievements.isEmpty)
        XCTAssertEqual(assembly.statisticsSnapshot, GameStatisticsSnapshot())

        let restarted = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 122),
            userDefaults: defaults
        )
        restarted.gameViewModel.send(.startNewGame)
        XCTAssertEqual(restarted.achievementSnapshot.unlockedCount, 0)
        XCTAssertEqual(restarted.statisticsSnapshot, GameStatisticsSnapshot())
    }
    #endif
}
