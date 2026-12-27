import XCTest
@testable import PuzzleGameCore

final class EndgameWarningPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryEndgameWarningPreferencesStore()
        let controller = EndgameWarningPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertEqual(controller.snapshot.emptyCellsThreshold, 2)
        XCTAssertEqual(controller.snapshot.alertStyle, .pulsingGlow)
        XCTAssertTrue(controller.snapshot.hapticWarningEnabled)
        XCTAssertFalse(controller.snapshot.soundWarningEnabled)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAlertStyle(.pulsingGlow))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEmptyCellsThreshold(10))
        XCTAssertEqual(controller.snapshot.emptyCellsThreshold, EndgameWarningBounds.maxEmptyCellsThreshold)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setEmptyCellsThreshold(0))
        XCTAssertEqual(controller.snapshot.emptyCellsThreshold, EndgameWarningBounds.minEmptyCellsThreshold)
    }

    func testWarningLevelsAndFeedbackGating() {
        let snapshot = EndgameWarningPreferencesSnapshot(
            isEnabled: true,
            emptyCellsThreshold: 2,
            alertStyle: .bannerAndPulse,
            hapticWarningEnabled: true,
            soundWarningEnabled: true
        )

        XCTAssertEqual(snapshot.warningLevel(emptyCells: 5, hasValidMerge: true), .none)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: 3, hasValidMerge: true), .none)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: 2, hasValidMerge: true), .caution)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: 1, hasValidMerge: true), .caution)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: 0, hasValidMerge: true), .critical)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: 0, hasValidMerge: false), .critical)
        XCTAssertEqual(snapshot.warningLevel(emptyCells: -1, hasValidMerge: false), .none)

        XCTAssertFalse(snapshot.shouldTriggerHaptic(emptyCells: 3, hasValidMerge: true))
        XCTAssertTrue(snapshot.shouldTriggerHaptic(emptyCells: 2, hasValidMerge: true))
        XCTAssertTrue(snapshot.shouldTriggerHaptic(emptyCells: 0, hasValidMerge: true))

        XCTAssertFalse(snapshot.shouldTriggerSound(emptyCells: 2, hasValidMerge: true))
        XCTAssertTrue(snapshot.shouldTriggerSound(emptyCells: 0, hasValidMerge: true))

        let disabled = EndgameWarningPreferencesSnapshot(isEnabled: false, hapticWarningEnabled: true, soundWarningEnabled: true)
        XCTAssertEqual(disabled.warningLevel(emptyCells: 0, hasValidMerge: false), .none)
        XCTAssertFalse(disabled.shouldTriggerHaptic(emptyCells: 0, hasValidMerge: false))
        XCTAssertFalse(disabled.shouldTriggerSound(emptyCells: 0, hasValidMerge: false))
    }

    func testUserDefaultsRoundTripAndCorruptedThresholdDecoding() throws {
        let suiteName = "EndgameWarningPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "endgameWarning.test"
        let store = UserDefaultsEndgameWarningPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = EndgameWarningPreferencesSnapshot(
            isEnabled: true,
            emptyCellsThreshold: 3,
            alertStyle: .subtleBorder,
            hapticWarningEnabled: false,
            soundWarningEnabled: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"isEnabled":true,"emptyCellsThreshold":9,"alertStyle":"pulsingGlow","hapticWarningEnabled":true,"soundWarningEnabled":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case EndgameWarningPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryEndgameWarningPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = EndgameWarningPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setSoundWarningEnabled(true))
        XCTAssertFalse(controller.snapshot.soundWarningEnabled)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
