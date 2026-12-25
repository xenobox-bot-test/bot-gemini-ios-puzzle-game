import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class DailyStreakShieldIntegrationTests: XCTestCase {
    func testFileBackedAssemblyPersistsResetsAndRecoversShieldStore() {
        let suiteName = "DailyStreakShieldIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-streak-shield-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let key = "test.daily_streak_shield.integration.v1"
        let first = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 903),
            userDefaults: defaults,
            dailyStreakShieldKey: key
        )
        XCTAssertTrue(first.earnDailyStreakShield())
        XCTAssertTrue(first.useDailyStreakShield(for: "2026-12-26"))

        let second = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 903),
            userDefaults: defaults,
            dailyStreakShieldKey: key
        )
        XCTAssertEqual(second.dailyStreakShieldSnapshot?.availableShields, 1)
        XCTAssertEqual(second.dailyStreakShieldSnapshot?.lastProtectedDateKey, "2026-12-26")

        let rootView = second.makeScreen().makeRootView()
        XCTAssertTrue(rootView.shouldShowDailyStreakShieldCard)

        second.resetAllPlayerProgress()
        XCTAssertEqual(second.dailyStreakShieldSnapshot?.availableShields, 1)
        XCTAssertNil(second.dailyStreakShieldSnapshot?.lastProtectedDateKey)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 903),
            userDefaults: defaults,
            dailyStreakShieldKey: key
        )
        XCTAssertEqual(broken.lastDailyStreakShieldError, .corruptedData)

        broken.resetDailyStreakShield()
        XCTAssertNil(broken.lastDailyStreakShieldError)
    }
}
#endif
