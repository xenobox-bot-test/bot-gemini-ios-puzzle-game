import XCTest
@testable import PuzzleGameCore

final class AutoRetryPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryAutoRetryPreferencesStore()
        let controller = AutoRetryPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.scope, .disabled)
        XCTAssertEqual(controller.snapshot.countdownSeconds, 4)
        XCTAssertEqual(controller.snapshot.maxLowScoreThreshold, 500)
        XCTAssertTrue(controller.snapshot.skipOnNewBest)
        XCTAssertTrue(controller.snapshot.cancelOnTap)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setScope(.disabled))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setCountdownSeconds(30))
        XCTAssertEqual(controller.snapshot.countdownSeconds, AutoRetryBounds.maxCountdownSeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setCountdownSeconds(0))
        XCTAssertEqual(controller.snapshot.countdownSeconds, AutoRetryBounds.minCountdownSeconds)

        XCTAssertTrue(controller.setMaxLowScoreThreshold(25_000))
        XCTAssertEqual(controller.snapshot.maxLowScoreThreshold, AutoRetryBounds.maxLowScoreThreshold)

        XCTAssertTrue(controller.setMaxLowScoreThreshold(-100))
        XCTAssertEqual(controller.snapshot.maxLowScoreThreshold, AutoRetryBounds.minLowScoreThreshold)
    }

    func testShouldAutoRetryMatrix() {
        let disabled = AutoRetryPreferencesSnapshot.default
        XCTAssertFalse(disabled.shouldAutoRetry(score: 100, isNewBest: false))

        let lowScore = AutoRetryPreferencesSnapshot(
            scope: .lowScoreOnly,
            countdownSeconds: 3,
            maxLowScoreThreshold: 400,
            skipOnNewBest: true
        )
        XCTAssertTrue(lowScore.shouldAutoRetry(score: 400, isNewBest: false))
        XCTAssertFalse(lowScore.shouldAutoRetry(score: 401, isNewBest: false))
        XCTAssertFalse(lowScore.shouldAutoRetry(score: -10, isNewBest: false))
        XCTAssertFalse(lowScore.shouldAutoRetry(score: 200, isNewBest: true))

        let always = AutoRetryPreferencesSnapshot(scope: .always, skipOnNewBest: true)
        XCTAssertTrue(always.shouldAutoRetry(score: 50_000, isNewBest: false))
        XCTAssertFalse(always.shouldAutoRetry(score: 50_000, isNewBest: true))

        let alwaysIncludeBest = AutoRetryPreferencesSnapshot(scope: .always, skipOnNewBest: false)
        XCTAssertTrue(alwaysIncludeBest.shouldAutoRetry(score: 50_000, isNewBest: true))
    }

    func testUserDefaultsRoundTripAndCorruptedDecoding() throws {
        let suiteName = "AutoRetryPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "autoRetry.test"
        let store = UserDefaultsAutoRetryPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = AutoRetryPreferencesSnapshot(
            scope: .lowScoreOnly,
            countdownSeconds: 6,
            maxLowScoreThreshold: 800,
            skipOnNewBest: false,
            cancelOnTap: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidCountdownJSON = """
        {"scope":"always","countdownSeconds":1,"maxLowScoreThreshold":500,"skipOnNewBest":true,"cancelOnTap":true}
        """.data(using: .utf8)
        defaults.set(invalidCountdownJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case AutoRetryPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }

        let invalidThresholdJSON = """
        {"scope":"lowScoreOnly","countdownSeconds":4,"maxLowScoreThreshold":20000,"skipOnNewBest":true,"cancelOnTap":true}
        """.data(using: .utf8)
        defaults.set(invalidThresholdJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case AutoRetryPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryAutoRetryPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = AutoRetryPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setCancelOnTap(false))
        XCTAssertTrue(controller.snapshot.cancelOnTap)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
