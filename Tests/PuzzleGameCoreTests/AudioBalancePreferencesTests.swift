import XCTest
@testable import PuzzleGameCore

final class AudioBalancePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryAudioBalancePreferencesStore()
        let controller = AudioBalancePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.monoDownmixEnabled)
        XCTAssertEqual(controller.snapshot.panBalance, 0.0, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.spatialAudioEnabled)
        XCTAssertTrue(controller.snapshot.duckDuringVoiceOver)
        XCTAssertEqual(controller.snapshot.voiceOverDuckingMultiplier, 0.4, accuracy: 0.001)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMonoDownmixEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPanBalance(-2.5))
        XCTAssertEqual(controller.snapshot.panBalance, AudioBalanceBounds.minPan, accuracy: 0.001)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setPanBalance(.nan))
        XCTAssertEqual(controller.snapshot.panBalance, 0.0, accuracy: 0.001)
        XCTAssertTrue(controller.setVoiceOverDuckingMultiplier(0.01))
        XCTAssertEqual(controller.snapshot.voiceOverDuckingMultiplier, AudioBalanceBounds.minDuckingMultiplier, accuracy: 0.001)
    }

    func testChannelGainsAndSpatialAudioDisablingInMono() {
        let pannedLeft = AudioBalancePreferencesSnapshot(
            monoDownmixEnabled: false,
            panBalance: -0.5,
            spatialAudioEnabled: true,
            duckDuringVoiceOver: true,
            voiceOverDuckingMultiplier: 0.5
        )
        XCTAssertTrue(pannedLeft.effectiveSpatialAudioEnabled())
        let normalGains = pannedLeft.channelGains(isVoiceOverSpeaking: false)
        XCTAssertEqual(normalGains.left, 1.0, accuracy: 0.001)
        XCTAssertEqual(normalGains.right, 0.5, accuracy: 0.001)

        let duckedGains = pannedLeft.channelGains(isVoiceOverSpeaking: true)
        XCTAssertEqual(duckedGains.left, 0.5, accuracy: 0.001)
        XCTAssertEqual(duckedGains.right, 0.25, accuracy: 0.001)

        let mono = AudioBalancePreferencesSnapshot(
            monoDownmixEnabled: true,
            panBalance: 0.6,
            spatialAudioEnabled: true,
            duckDuringVoiceOver: false,
            voiceOverDuckingMultiplier: 0.3
        )
        XCTAssertFalse(mono.effectiveSpatialAudioEnabled())
        let monoGains = mono.channelGains(isVoiceOverSpeaking: true)
        XCTAssertEqual(monoGains.left, 0.4, accuracy: 0.001)
        XCTAssertEqual(monoGains.right, 1.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedPanDecoding() throws {
        let suiteName = "AudioBalancePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "audioBalance.test"
        let store = UserDefaultsAudioBalancePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = AudioBalancePreferencesSnapshot(
            monoDownmixEnabled: true,
            panBalance: 0.25,
            spatialAudioEnabled: false,
            duckDuringVoiceOver: true,
            voiceOverDuckingMultiplier: 0.6
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"monoDownmixEnabled":false,"panBalance":1.8,"spatialAudioEnabled":true,"duckDuringVoiceOver":true,"voiceOverDuckingMultiplier":0.5}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case AudioBalancePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryAudioBalancePreferencesStore()
        store.forcedLoadError = .corruptedData("bad payload")
        let controller = AudioBalancePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("bad payload"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setMonoDownmixEnabled(true))
        XCTAssertFalse(controller.snapshot.monoDownmixEnabled)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
