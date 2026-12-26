import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameAppAssemblyErrorRecoveryIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-error-recovery-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "puzzle.error.recovery.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return (defaults, suiteName)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedStoresAndClearsAfterResetAll() throws {
        let tempDir = try makeTempDirectory()
        let (defaults, _) = makeIsolatedDefaults()
        let corrupted = Data("corrupted-json".utf8)

        defaults.set(corrupted, forKey: "puzzle_game.daily_play_goal.v1")
        defaults.set(corrupted, forKey: "puzzle_game.coin_wallet.v1")
        defaults.set(corrupted, forKey: "puzzle_game.hint_quota.v1")
        defaults.set(corrupted, forKey: "puzzle_game.power_ups.v1")
        defaults.set(corrupted, forKey: "puzzle_game.weekly_leaderboard.v1")
        defaults.set(corrupted, forKey: "puzzle_game.combo_streak.v1")
        defaults.set(corrupted, forKey: "puzzle_game.board_snapshot_gallery.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 4242),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(rootView.activeStoreErrorCount, 7)
        XCTAssertTrue(rootView.hasActiveStoreErrors)
        XCTAssertEqual(rootView.storeErrorRecoverySummary, "7 features need attention")
        XCTAssertEqual(rootView.storeErrorRecoveryHint, "Review the highlighted error banners below to reset or retry.")

        assembly.resetAllPlayerProgress()
        let recoveredRootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(recoveredRootView.activeStoreErrorCount, 0)
        XCTAssertFalse(recoveredRootView.hasActiveStoreErrors)
        XCTAssertNil(recoveredRootView.storeErrorRecoverySummary)
        XCTAssertNil(recoveredRootView.storeErrorRecoveryHint)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSingleCorruptedStoreClearsViaRootViewResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let (defaults, _) = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.weekly_leaderboard.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 4243),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertTrue(rootView.hasActiveStoreErrors)
        XCTAssertEqual(rootView.storeErrorRecoverySummary, "1 feature needs attention")
        XCTAssertEqual(rootView.storeErrorRecoveryHint, "Review the highlighted error banner below to reset or retry.")
        XCTAssertNotNil(rootView.onResetWeeklyLeaderboard)

        rootView.onResetWeeklyLeaderboard?()
        let recoveredRootView = assembly.makeScreen().makeRootView()

        XCTAssertEqual(recoveredRootView.activeStoreErrorCount, 0)
        XCTAssertFalse(recoveredRootView.hasActiveStoreErrors)
        XCTAssertNil(recoveredRootView.storeErrorRecoverySummary)
        XCTAssertNil(recoveredRootView.storeErrorRecoveryHint)
    }
    #endif
}
