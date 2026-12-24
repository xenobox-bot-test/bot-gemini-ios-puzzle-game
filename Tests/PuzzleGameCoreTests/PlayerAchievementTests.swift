import XCTest
@testable import PuzzleGameCore

final class PlayerAchievementTests: XCTestCase {
    func testEvaluateUnlocksTileMilestonesAndPreservesOriginalTimestamp() {
        var tracker = PlayerAchievementTracker()
        let firstTime = Date(timeIntervalSince1970: 1_700_000_000)
        let laterTime = Date(timeIntervalSince1970: 1_700_086_400)

        let firstUnlocked = tracker.evaluate(
            PlayerAchievementEvaluationInput(highestTile: 1024),
            now: firstTime
        )
        XCTAssertEqual(firstUnlocked, [.tile512, .tile1024])
        XCTAssertEqual(tracker.snapshot.unlockedCount, 2)
        XCTAssertEqual(tracker.snapshot.unlockedRecords[.tile512]?.unlockedAt, firstTime)

        let secondUnlocked = tracker.evaluate(
            PlayerAchievementEvaluationInput(highestTile: 2048),
            now: laterTime
        )
        XCTAssertEqual(secondUnlocked, [.tile2048])
        XCTAssertEqual(tracker.snapshot.unlockedRecords[.tile512]?.unlockedAt, firstTime)
        XCTAssertEqual(tracker.snapshot.unlockedRecords[.tile2048]?.unlockedAt, laterTime)
        XCTAssertEqual(tracker.snapshot.progressRatio, 3.0 / 7.0, accuracy: 0.0001)
    }

    func testEvaluateUnlocksEndlessComboAndDailyAchievements() {
        var tracker = PlayerAchievementTracker(comboMasterThreshold: 4)
        let now = Date(timeIntervalSince1970: 1_700_100_000)

        let unlocked = tracker.evaluate(
            PlayerAchievementEvaluationInput(
                highestTile: 4096,
                isEndlessMode: true,
                bestCombo: 4,
                completedDailyChallenge: true
            ),
            now: now
        )
        XCTAssertEqual(unlocked, PlayerAchievementID.allCases)
        XCTAssertTrue(tracker.snapshot.lockedIDs.isEmpty)
        XCTAssertEqual(tracker.summaryText, "7/7 Achievements Unlocked")
    }

    func testComboThresholdMustBeMetAndResetClearsSnapshot() {
        var tracker = PlayerAchievementTracker(comboMasterThreshold: 5)
        let unlocked = tracker.evaluate(
            PlayerAchievementEvaluationInput(bestCombo: 4)
        )
        XCTAssertTrue(unlocked.isEmpty)
        XCTAssertFalse(tracker.snapshot.isUnlocked(.comboMaster))

        _ = tracker.evaluate(PlayerAchievementEvaluationInput(bestCombo: 5))
        XCTAssertTrue(tracker.snapshot.isUnlocked(.comboMaster))

        tracker.reset()
        XCTAssertEqual(tracker.snapshot.unlockedCount, 0)
        XCTAssertEqual(tracker.snapshot.lockedIDs, PlayerAchievementID.allCases)
    }

    func testInMemoryAndUserDefaultsPersistenceRoundTrip() throws {
        var tracker = PlayerAchievementTracker()
        let unlockDate = Date(timeIntervalSince1970: 1_700_200_000)
        tracker.evaluate(
            PlayerAchievementEvaluationInput(highestTile: 512, completedDailyChallenge: true),
            now: unlockDate
        )

        let memoryStore = InMemoryPlayerAchievementStore()
        try memoryStore.save(tracker.snapshot)
        XCTAssertEqual(memoryStore.load(), tracker.snapshot)

        let suiteName = "PlayerAchievementTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let defaultsStore = UserDefaultsPlayerAchievementStore(userDefaults: defaults)
        XCTAssertEqual(defaultsStore.load().unlockedCount, 0)
        try defaultsStore.save(tracker.snapshot)
        XCTAssertEqual(defaultsStore.load(), tracker.snapshot)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryViewHeaderReflectsUnlockedCount() {
        var snapshot = PlayerAchievementSnapshot()
        snapshot.unlock(.tile512, at: Date(timeIntervalSince1970: 1_700_000_000))
        snapshot.unlock(.firstEndless, at: Date(timeIntervalSince1970: 1_700_000_100))
        let view = PlayerAchievementSummaryView(snapshot: snapshot)
        XCTAssertEqual(view.headerText, "2/7 Unlocked")
    }
    #endif
}
