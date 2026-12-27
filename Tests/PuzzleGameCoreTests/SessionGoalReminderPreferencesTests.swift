import XCTest
@testable import PuzzleGameCore

final class SessionGoalReminderPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySessionGoalReminderPreferencesStore()
        let controller = SessionGoalReminderPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.mode, .progressBar)
        XCTAssertEqual(controller.snapshot.targetScore, 5000)
        XCTAssertEqual(controller.snapshot.remindIntervalPercent, 25)
        XCTAssertTrue(controller.snapshot.showRemainingPoints)
        XCTAssertTrue(controller.snapshot.playChimeOnReach)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMode(.progressBar))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setTargetScore(200_000))
        XCTAssertEqual(controller.snapshot.targetScore, SessionGoalReminderBounds.maxTargetScore)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setTargetScore(100))
        XCTAssertEqual(controller.snapshot.targetScore, SessionGoalReminderBounds.minTargetScore)

        XCTAssertTrue(controller.setRemindIntervalPercent(100))
        XCTAssertEqual(controller.snapshot.remindIntervalPercent, SessionGoalReminderBounds.maxRemindIntervalPercent)

        XCTAssertTrue(controller.setRemindIntervalPercent(5))
        XCTAssertEqual(controller.snapshot.remindIntervalPercent, SessionGoalReminderBounds.minRemindIntervalPercent)
    }

    func testProgressAndRemainingCalculations() {
        let off = SessionGoalReminderPreferencesSnapshot(mode: .off, targetScore: 1000)
        XCTAssertEqual(off.progressRatio(forScore: 500), 0.0, accuracy: 0.0001)

        let active = SessionGoalReminderPreferencesSnapshot(mode: .progressBar, targetScore: 1000)
        XCTAssertEqual(active.progressRatio(forScore: -50), 0.0, accuracy: 0.0001)
        XCTAssertEqual(active.progressRatio(forScore: 250), 0.25, accuracy: 0.0001)
        XCTAssertEqual(active.progressRatio(forScore: 1500), 1.0, accuracy: 0.0001)
        XCTAssertEqual(active.remainingPoints(forScore: 250), 750)
        XCTAssertEqual(active.remainingPoints(forScore: 1500), 0)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.sessionGoalReminderPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSessionGoalReminderPreferencesStore(defaults: defaults)
        let snapshot = SessionGoalReminderPreferencesSnapshot(
            mode: .milestoneAlert,
            targetScore: 10_000,
            remindIntervalPercent: 50,
            showRemainingPoints: false,
            playChimeOnReach: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidTarget = Data(#"{"targetScore":100}"#.utf8)
        defaults.set(invalidTarget, forKey: UserDefaultsSessionGoalReminderPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidInterval = Data(#"{"remindIntervalPercent":10}"#.utf8)
        defaults.set(invalidInterval, forKey: UserDefaultsSessionGoalReminderPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemorySessionGoalReminderPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = SessionGoalReminderPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setMode(.off))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.mode, .progressBar)

        XCTAssertTrue(controller.setPlayChimeOnReach(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.playChimeOnReach)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
