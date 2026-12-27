import XCTest
@testable import PuzzleGameCore

final class ScoreCounterPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryScoreCounterPreferencesStore()
        let controller = ScoreCounterPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.animateRollUp)
        XCTAssertEqual(controller.snapshot.rollUpDurationMilliseconds, 300)
        XCTAssertTrue(controller.snapshot.showDeltaPopup)
        XCTAssertFalse(controller.snapshot.useCompactFormat)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAnimateRollUp(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setRollUpDurationMilliseconds(2000))
        XCTAssertEqual(controller.snapshot.rollUpDurationMilliseconds, ScoreCounterBounds.maxRollUpDurationMilliseconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setRollUpDurationMilliseconds(20))
        XCTAssertEqual(controller.snapshot.rollUpDurationMilliseconds, ScoreCounterBounds.minRollUpDurationMilliseconds)
    }

    func testFormattingAndEffectiveDuration() {
        let standard = ScoreCounterPreferencesSnapshot(animateRollUp: true, rollUpDurationMilliseconds: 450, useCompactFormat: false)
        XCTAssertEqual(standard.effectiveRollUpDurationMilliseconds(delta: 16), 450)
        XCTAssertEqual(standard.effectiveRollUpDurationMilliseconds(delta: 0), 0)
        XCTAssertEqual(standard.effectiveRollUpDurationMilliseconds(delta: -4), 0)
        XCTAssertEqual(standard.formattedScore(12500), "12500")
        XCTAssertEqual(standard.formattedScore(-100), "0")

        let compact = ScoreCounterPreferencesSnapshot(animateRollUp: false, rollUpDurationMilliseconds: 450, useCompactFormat: true)
        XCTAssertEqual(compact.effectiveRollUpDurationMilliseconds(delta: 32), 0)
        XCTAssertEqual(compact.formattedScore(950), "950")
        XCTAssertEqual(compact.formattedScore(1500), "1.5K")
        XCTAssertEqual(compact.formattedScore(2_350_000), "2.4M")
    }

    func testUserDefaultsRoundTripAndCorruptedDurationDecoding() throws {
        let suiteName = "ScoreCounterPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "scoreCounter.test"
        let store = UserDefaultsScoreCounterPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = ScoreCounterPreferencesSnapshot(
            animateRollUp: false,
            rollUpDurationMilliseconds: 500,
            showDeltaPopup: false,
            useCompactFormat: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"animateRollUp":true,"rollUpDurationMilliseconds":50,"showDeltaPopup":true,"useCompactFormat":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case ScoreCounterPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryScoreCounterPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = ScoreCounterPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setShowDeltaPopup(false))
        XCTAssertTrue(controller.snapshot.showDeltaPopup)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
