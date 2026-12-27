import XCTest
@testable import PuzzleGameCore

final class BackupReminderPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryBackupReminderPreferencesStore()
        let controller = BackupReminderPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.cadence, .weekly)
        XCTAssertEqual(controller.snapshot.minimumUnsavedGames, 5)
        XCTAssertTrue(controller.snapshot.respectQuietHours)
        XCTAssertNil(controller.snapshot.lastBackupTimestamp)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMinimumUnsavedGames(999))
        XCTAssertEqual(controller.snapshot.minimumUnsavedGames, BackupReminderBounds.maxUnsavedGamesThreshold)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.markBackupCompleted(at: 1_700_000_000))
        XCTAssertEqual(controller.snapshot.lastBackupTimestamp, 1_700_000_000)
        XCTAssertTrue(controller.markBackupCompleted(at: -50))
        XCTAssertNil(controller.snapshot.lastBackupTimestamp)
    }

    func testShouldPromptBackupPolicy() {
        let base: TimeInterval = 1_700_000_000
        let initial = BackupReminderPreferencesSnapshot(
            enabled: true,
            cadence: .weekly,
            minimumUnsavedGames: 5,
            respectQuietHours: true,
            lastBackupTimestamp: nil
        )
        XCTAssertFalse(initial.shouldPromptBackup(now: base, unsavedGames: 4, isQuietHours: false))
        XCTAssertFalse(initial.shouldPromptBackup(now: base, unsavedGames: 5, isQuietHours: true))
        XCTAssertTrue(initial.shouldPromptBackup(now: base, unsavedGames: 5, isQuietHours: false))

        let backedUp = BackupReminderPreferencesSnapshot(
            enabled: true,
            cadence: .weekly,
            minimumUnsavedGames: 3,
            respectQuietHours: false,
            lastBackupTimestamp: base
        )
        XCTAssertFalse(backedUp.shouldPromptBackup(now: base + 6 * 86_400, unsavedGames: 10, isQuietHours: true))
        XCTAssertTrue(backedUp.shouldPromptBackup(now: base + 7 * 86_400, unsavedGames: 3, isQuietHours: true))
        XCTAssertFalse(backedUp.shouldPromptBackup(now: .nan, unsavedGames: 10, isQuietHours: false))
    }

    func testUserDefaultsRoundTripAndCorruptedThresholdDecoding() throws {
        let suiteName = "BackupReminderPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "backupReminder.test"
        let store = UserDefaultsBackupReminderPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = BackupReminderPreferencesSnapshot(
            enabled: true,
            cadence: .biweekly,
            minimumUnsavedGames: 10,
            respectQuietHours: false,
            lastBackupTimestamp: 1_700_010_000
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"cadence":"weekly","minimumUnsavedGames":100,"respectQuietHours":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case BackupReminderPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryBackupReminderPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = BackupReminderPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setCadence(.monthly))
        XCTAssertEqual(controller.snapshot.cadence, .weekly)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
