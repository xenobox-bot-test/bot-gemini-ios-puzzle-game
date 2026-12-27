import XCTest
@testable import PuzzleGameCore

final class DailyStreakBadgePreferencesTests: XCTestCase {
    func testSnapshotClampingGlowAndFiniteIntensity() {
        let clamped = DailyStreakBadgePreferencesSnapshot(
            isEnabled: true,
            placement: .boardCorner,
            reminderDays: 99,
            glowThresholdDays: 1,
            showFreezeCount: false
        )
        XCTAssertEqual(clamped.reminderDays, DailyStreakBadgeBounds.maxReminderDays)
        XCTAssertEqual(clamped.glowThresholdDays, DailyStreakBadgeBounds.minGlowThresholdDays)
        XCTAssertTrue(clamped.shouldGlow(streakDays: 3))
        XCTAssertFalse(clamped.shouldGlow(streakDays: 2))

        let standard = DailyStreakBadgePreferencesSnapshot(glowThresholdDays: 10)
        XCTAssertEqual(standard.glowIntensity(streakDays: .nan), 0)
        XCTAssertEqual(standard.glowIntensity(streakDays: .infinity), 0)
        XCTAssertEqual(standard.glowIntensity(streakDays: 9), 0)
        XCTAssertEqual(standard.glowIntensity(streakDays: 10), 0.35, accuracy: 0.0001)
        XCTAssertEqual(standard.glowIntensity(streakDays: 25), 1.0, accuracy: 0.0001)

        let disabled = DailyStreakBadgePreferencesSnapshot(isEnabled: false, glowThresholdDays: 3)
        XCTAssertFalse(disabled.shouldGlow(streakDays: 100))
        XCTAssertEqual(disabled.glowIntensity(streakDays: 100), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = DailyStreakBadgePreferencesSnapshot(
            isEnabled: true,
            placement: .hiddenInGame,
            reminderDays: 7,
            glowThresholdDays: 14,
            showFreezeCount: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(DailyStreakBadgePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidReminder = """
        {"isEnabled":true,"placement":"header","reminderDays":0,"glowThresholdDays":7,"showFreezeCount":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(DailyStreakBadgePreferencesSnapshot.self, from: invalidReminder))

        let invalidGlow = """
        {"isEnabled":true,"placement":"header","reminderDays":3,"glowThresholdDays":150,"showFreezeCount":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(DailyStreakBadgePreferencesSnapshot.self, from: invalidGlow))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "DailyStreakBadgePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsDailyStreakBadgePreferencesStore(userDefaults: defaults, storageKey: "test.streak")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = DailyStreakBadgePreferencesSnapshot(
            isEnabled: true,
            placement: .boardCorner,
            reminderDays: 5,
            glowThresholdDays: 21,
            showFreezeCount: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.streak")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryDailyStreakBadgePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = DailyStreakBadgePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPlacement(.header))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setPlacement(.hiddenInGame))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.placement, .header)

        XCTAssertTrue(controller.setGlowThresholdDays(14))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.glowThresholdDays, 14)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
