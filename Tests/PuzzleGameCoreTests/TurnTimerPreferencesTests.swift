import XCTest
@testable import PuzzleGameCore

final class TurnTimerPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTurnTimerPreferencesStore()
        let controller = TurnTimerPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.secondsPerMove, 15)
        XCTAssertEqual(controller.snapshot.warningThresholdSeconds, 5)
        XCTAssertEqual(controller.snapshot.timeoutBehavior, .pauseAndWarn)
        XCTAssertTrue(controller.snapshot.playWarningHaptic)
        XCTAssertTrue(controller.snapshot.pauseWhileBackgrounded)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setSecondsPerMove(120))
        XCTAssertEqual(controller.snapshot.secondsPerMove, TurnTimerBounds.maxSecondsPerMove)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setWarningThresholdSeconds(12))
        XCTAssertEqual(controller.snapshot.warningThresholdSeconds, 12)

        XCTAssertTrue(controller.setSecondsPerMove(2))
        XCTAssertEqual(controller.snapshot.secondsPerMove, TurnTimerBounds.minSecondsPerMove)
        XCTAssertEqual(controller.snapshot.warningThresholdSeconds, 4)

        XCTAssertTrue(controller.setWarningThresholdSeconds(0))
        XCTAssertEqual(controller.snapshot.warningThresholdSeconds, TurnTimerBounds.minWarningThresholdSeconds)
    }

    func testEvaluateStatusMatrix() {
        let disabled = TurnTimerPreferencesSnapshot(isEnabled: false)
        XCTAssertEqual(disabled.evaluate(remainingSeconds: 10), .disabled)
        XCTAssertEqual(disabled.evaluate(remainingSeconds: 0), .disabled)

        let enabled = TurnTimerPreferencesSnapshot(
            isEnabled: true,
            secondsPerMove: 15,
            warningThresholdSeconds: 5
        )
        XCTAssertEqual(enabled.evaluate(remainingSeconds: 15), .normal)
        XCTAssertEqual(enabled.evaluate(remainingSeconds: 6), .normal)
        XCTAssertEqual(enabled.evaluate(remainingSeconds: 5), .warning)
        XCTAssertEqual(enabled.evaluate(remainingSeconds: 1), .warning)
        XCTAssertEqual(enabled.evaluate(remainingSeconds: 0), .expired)
        XCTAssertEqual(enabled.evaluate(remainingSeconds: -3), .expired)
    }

    func testCodableValidationAndUserDefaultsRoundtrip() throws {
        let suiteName = "com.puzzlegame.turnTimerPreferences.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsTurnTimerPreferencesStore(defaults: defaults)
        let snapshot = TurnTimerPreferencesSnapshot(
            isEnabled: true,
            secondsPerMove: 20,
            warningThresholdSeconds: 6,
            timeoutBehavior: .autoMoveRandom,
            playWarningHaptic: false,
            pauseWhileBackgrounded: false
        )

        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(store.load(), .success(snapshot))

        let invalidMove = Data(#"{"secondsPerMove":120}"#.utf8)
        defaults.set(invalidMove, forKey: UserDefaultsTurnTimerPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let invalidWarning = Data(#"{"warningThresholdSeconds":1}"#.utf8)
        defaults.set(invalidWarning, forKey: UserDefaultsTurnTimerPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let inconsistentWarningEqual = Data(#"{"secondsPerMove":5,"warningThresholdSeconds":5}"#.utf8)
        defaults.set(inconsistentWarningEqual, forKey: UserDefaultsTurnTimerPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        let inconsistentWarningHigher = Data(#"{"secondsPerMove":5,"warningThresholdSeconds":10}"#.utf8)
        defaults.set(inconsistentWarningHigher, forKey: UserDefaultsTurnTimerPreferencesStore.defaultStorageKey)
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertEqual(TurnTimerBounds.maxWarningThreshold(forSecondsPerMove: 5), 4)
        XCTAssertEqual(TurnTimerBounds.maxWarningThreshold(forSecondsPerMove: 10), 9)
        XCTAssertEqual(TurnTimerBounds.maxWarningThreshold(forSecondsPerMove: 30), 15)

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testStoreErrorsRecoveryAndReset() {
        let store = InMemoryTurnTimerPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = TurnTimerPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setTimeoutBehavior(.endRun))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.timeoutBehavior, .pauseAndWarn)

        XCTAssertTrue(controller.setPlayWarningHaptic(false))
        XCTAssertNil(controller.error)
        XCTAssertFalse(controller.snapshot.playWarningHaptic)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
