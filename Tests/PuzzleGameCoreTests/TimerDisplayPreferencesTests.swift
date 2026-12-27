import XCTest
@testable import PuzzleGameCore

final class TimerDisplayPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTimerDisplayPreferencesStore()
        let controller = TimerDisplayPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.displayMode, .elapsed)
        XCTAssertFalse(controller.snapshot.showTenthsOfSecond)
        XCTAssertEqual(controller.snapshot.pulseWarningSeconds, 15)
        XCTAssertTrue(controller.snapshot.dimWhenPaused)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setDisplayMode(.elapsed))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPulseWarningSeconds(120))
        XCTAssertEqual(controller.snapshot.pulseWarningSeconds, TimerDisplayBounds.maxPulseWarningSeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setPulseWarningSeconds(1))
        XCTAssertEqual(controller.snapshot.pulseWarningSeconds, TimerDisplayBounds.minPulseWarningSeconds)
    }

    func testFormattingAndWarningPulse() {
        let elapsed = TimerDisplayPreferencesSnapshot(displayMode: .elapsed, showTenthsOfSecond: false, pulseWarningSeconds: 20)
        XCTAssertEqual(elapsed.formattedTime(seconds: 125.4), "02:05")
        XCTAssertEqual(elapsed.formattedTime(seconds: -5), "00:00")
        XCTAssertEqual(elapsed.formattedTime(seconds: .nan), "00:00")
        XCTAssertFalse(elapsed.shouldPulseWarning(remainingSeconds: 10))

        let countdown = TimerDisplayPreferencesSnapshot(displayMode: .countdown, showTenthsOfSecond: true, pulseWarningSeconds: 20)
        XCTAssertEqual(countdown.formattedTime(seconds: 65.39), "01:05.3")
        XCTAssertEqual(countdown.formattedTime(seconds: .infinity), "00:00.0")
        XCTAssertTrue(countdown.shouldPulseWarning(remainingSeconds: 20))
        XCTAssertTrue(countdown.shouldPulseWarning(remainingSeconds: 5.5))
        XCTAssertFalse(countdown.shouldPulseWarning(remainingSeconds: 20.1))
        XCTAssertFalse(countdown.shouldPulseWarning(remainingSeconds: 0))
        XCTAssertFalse(countdown.shouldPulseWarning(remainingSeconds: .nan))
    }

    func testUserDefaultsRoundTripAndCorruptedWarningDecoding() throws {
        let suiteName = "TimerDisplayPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "timerDisplay.test"
        let store = UserDefaultsTimerDisplayPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = TimerDisplayPreferencesSnapshot(
            displayMode: .countdown,
            showTenthsOfSecond: true,
            pulseWarningSeconds: 30,
            dimWhenPaused: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"displayMode":"countdown","showTenthsOfSecond":false,"pulseWarningSeconds":90,"dimWhenPaused":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case TimerDisplayPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryTimerDisplayPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = TimerDisplayPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setDimWhenPaused(false))
        XCTAssertTrue(controller.snapshot.dimWhenPaused)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
