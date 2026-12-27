import XCTest
@testable import PuzzleGameCore

final class PorcelainChimeAudioPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(PorcelainChimeAudioBounds.clampVolume(-0.3), 0.0)
        XCTAssertEqual(PorcelainChimeAudioBounds.clampVolume(1.5), 1.0)
        XCTAssertEqual(
            PorcelainChimeAudioBounds.clampVolume(.nan),
            PorcelainChimeAudioBounds.defaultVolume
        )
        XCTAssertEqual(
            PorcelainChimeAudioBounds.clampVolume(.infinity),
            PorcelainChimeAudioBounds.defaultVolume
        )
        XCTAssertFalse(PorcelainChimeAudioBounds.clampVolume(-0.0).sign == .minus)

        XCTAssertEqual(
            PorcelainChimeAudioBounds.clampDecaySeconds(0.05),
            PorcelainChimeAudioBounds.minDecaySeconds
        )
        XCTAssertEqual(
            PorcelainChimeAudioBounds.clampDecaySeconds(5.0),
            PorcelainChimeAudioBounds.maxDecaySeconds
        )
        XCTAssertEqual(
            PorcelainChimeAudioBounds.clampDecaySeconds(.nan),
            PorcelainChimeAudioBounds.defaultDecaySeconds
        )
    }

    func testEffectiveGainAndResonanceFrequencyGuards() {
        let normal = PorcelainChimeAudioPreferencesSnapshot(
            bellPitch: .alto,
            volume: 0.5,
            decaySeconds: 1.2,
            muteDuringFocusEnabled: true
        )
        XCTAssertEqual(normal.effectiveGain(comboStep: 3, isFocusActive: true), 0.0)
        XCTAssertGreaterThan(
            normal.effectiveGain(comboStep: 5, isFocusActive: false),
            normal.effectiveGain(comboStep: 0, isFocusActive: false)
        )
        XCTAssertEqual(
            normal.effectiveGain(comboStep: 12, isFocusActive: false),
            normal.effectiveGain(comboStep: 99, isFocusActive: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            normal.effectiveGain(comboStep: -4, isFocusActive: false),
            normal.effectiveGain(comboStep: 0, isFocusActive: false),
            accuracy: 0.0001
        )

        XCTAssertEqual(
            normal.resonanceFrequencyHz(chainDepth: -2),
            PorcelainBellPitch.alto.baseFrequencyHz,
            accuracy: 0.0001
        )
        XCTAssertGreaterThan(
            normal.resonanceFrequencyHz(chainDepth: 4),
            normal.resonanceFrequencyHz(chainDepth: 0)
        )
        XCTAssertEqual(
            normal.resonanceFrequencyHz(chainDepth: 8),
            normal.resonanceFrequencyHz(chainDepth: 50),
            accuracy: 0.0001
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = PorcelainChimeAudioPreferencesSnapshot(
            bellPitch: .harmonic,
            volume: 0.75,
            decaySeconds: 1.8,
            muteDuringFocusEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(PorcelainChimeAudioPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidVolume = Data(
            #"{"bellPitch":"alto","volume":1.4,"decaySeconds":1.1,"muteDuringFocusEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(PorcelainChimeAudioPreferencesSnapshot.self, from: invalidVolume)
        )

        let invalidDecay = Data(
            #"{"bellPitch":"alto","volume":0.6,"decaySeconds":0.05,"muteDuringFocusEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(PorcelainChimeAudioPreferencesSnapshot.self, from: invalidDecay)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "PorcelainChimeAudioTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsPorcelainChimeAudioPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = PorcelainChimeAudioPreferencesSnapshot(
            bellPitch: .soprano,
            volume: 0.42,
            decaySeconds: 2.2,
            muteDuringFocusEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsPorcelainChimeAudioPreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData failure.")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(try? store.load().get(), .default)
    }

    @MainActor
    func testControllerMutationsErrorHandlingAndReset() {
        let store = InMemoryPorcelainChimeAudioPreferencesStore()
        let controller = PorcelainChimeAudioPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBellPitch(.harmonic)
        controller.setVolume(0.85)
        controller.setDecaySeconds(2.4)
        controller.setMuteDuringFocusEnabled(true)
        XCTAssertEqual(controller.snapshot.bellPitch, .harmonic)
        XCTAssertEqual(controller.snapshot.volume, 0.85, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.decaySeconds, 2.4, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.muteDuringFocusEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBellPitch(.soprano)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bellPitch, .harmonic)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
