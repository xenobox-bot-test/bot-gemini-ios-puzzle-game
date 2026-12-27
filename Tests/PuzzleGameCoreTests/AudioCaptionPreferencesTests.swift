import XCTest
@testable import PuzzleGameCore

final class AudioCaptionPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryAudioCaptionPreferencesStore()
        let controller = AudioCaptionPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.placement, .bottom)
        XCTAssertEqual(controller.snapshot.textScale, 1.0)
        XCTAssertEqual(controller.snapshot.backgroundOpacity, 0.75)
        XCTAssertEqual(controller.snapshot.displayDurationSeconds, 2.0)
        XCTAssertTrue(controller.snapshot.includeAmbientGameplayCues)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setTextScale(3.0))
        XCTAssertEqual(controller.snapshot.textScale, AudioCaptionBounds.maxScale)
        XCTAssertTrue(controller.setBackgroundOpacity(0.1))
        XCTAssertEqual(controller.snapshot.backgroundOpacity, AudioCaptionBounds.minBackgroundOpacity)
        XCTAssertTrue(controller.setDisplayDurationSeconds(.nan))
        XCTAssertEqual(controller.snapshot.displayDurationSeconds, 2.0)
    }

    func testCaptionVisibilityAndResolvedDuration() {
        let disabled = AudioCaptionPreferencesSnapshot.default
        XCTAssertFalse(disabled.shouldShowCaption(for: .gameplay))
        XCTAssertFalse(disabled.shouldShowCaption(for: .timerWarning))

        let focused = AudioCaptionPreferencesSnapshot(
            enabled: true,
            placement: .top,
            textScale: 1.2,
            backgroundOpacity: 0.9,
            displayDurationSeconds: 4.0,
            includeAmbientGameplayCues: false
        )
        XCTAssertFalse(focused.shouldShowCaption(for: .gameplay))
        XCTAssertTrue(focused.shouldShowCaption(for: .combo))
        XCTAssertTrue(focused.shouldShowCaption(for: .timerWarning))
        XCTAssertTrue(focused.shouldShowCaption(for: .milestone))
        XCTAssertEqual(focused.resolvedDurationSeconds(for: .gameplay), 4.0, accuracy: 0.001)
        XCTAssertEqual(focused.resolvedDurationSeconds(for: .combo), 4.6, accuracy: 0.001)
        XCTAssertEqual(focused.resolvedDurationSeconds(for: .timerWarning), 5.0, accuracy: 0.001)
        XCTAssertEqual(focused.resolvedDurationSeconds(for: .milestone), 5.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedScaleDecoding() throws {
        let suiteName = "AudioCaptionPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "audioCaption.test"
        let store = UserDefaultsAudioCaptionPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = AudioCaptionPreferencesSnapshot(
            enabled: true,
            placement: .top,
            textScale: 1.3,
            backgroundOpacity: 0.85,
            displayDurationSeconds: 3.5,
            includeAmbientGameplayCues: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"placement":"bottom","textScale":2.5,"backgroundOpacity":0.8,"displayDurationSeconds":2.0,"includeAmbientGameplayCues":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case AudioCaptionPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryAudioCaptionPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = AudioCaptionPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setPlacement(.top))
        XCTAssertEqual(controller.snapshot.placement, .bottom)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
