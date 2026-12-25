import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyPersistenceTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFileBackedAssemblyPersistsAchievementsAndStatisticsAcrossRestart() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PuzzleGameAppAssemblyPersistenceTests.\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "PuzzleGameAppAssemblyPersistenceTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let gameStore = FileGameStateStore(fileURL: tempDir.appendingPathComponent("game-state.json"))
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2560)
        try gameStore.save(GameSession(board: wonBoard, bestScore: 2560))

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 111),
            userDefaults: defaults
        )

        XCTAssertEqual(firstAssembly.achievementSnapshot.unlockedIDs, [.tile512, .tile1024, .tile2048])
        XCTAssertEqual(firstAssembly.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(firstAssembly.statisticsSnapshot.totalWins, 1)
        XCTAssertEqual(firstAssembly.statisticsSnapshot.bestScore, 2560)

        firstAssembly.gameViewModel.continuePlayingEndless()
        XCTAssertTrue(firstAssembly.achievementSnapshot.isUnlocked(.firstEndless))
        XCTAssertEqual(firstAssembly.achievementSnapshot.unlockedCount, 4)

        let restartedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 112),
            userDefaults: defaults
        )

        XCTAssertEqual(restartedAssembly.achievementSnapshot.unlockedCount, 4)
        XCTAssertTrue(restartedAssembly.achievementSnapshot.isUnlocked(.firstEndless))
        XCTAssertEqual(restartedAssembly.statisticsSnapshot.totalGamesPlayed, 1)
        XCTAssertEqual(restartedAssembly.statisticsSnapshot.totalWins, 1)
        XCTAssertEqual(restartedAssembly.statisticsSnapshot.bestScore, 2560)
        XCTAssertEqual(restartedAssembly.achievementSummaryText, "4/7 Achievements Unlocked")
        XCTAssertEqual(restartedAssembly.statisticsSummaryText, "1 Games · 100% Win Rate · Best 2560 · Streak 1")

        let rootView = restartedAssembly.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowAchievementSummary)
        XCTAssertTrue(rootView.shouldShowStatisticsSummary)
    }
    #endif
}
