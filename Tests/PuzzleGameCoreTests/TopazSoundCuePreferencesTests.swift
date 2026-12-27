import XCTest
@testable import PuzzleGameCore

final class TopazSoundCuePreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = TopazSoundCuePreferencesSnapshot.default
        XCTAssertEqual(snapshot.cueTheme, .chime)
        XCTAssertEqual(snapshot.cueVolume, 0.75, accuracy: 0.0001)
        XCTAssertEqual(snapshot.pitchShift, 0.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.muteDuringCallsEnabled)

        let zeroed = TopazSoundCuePreferencesSnapshot(
            cueTheme: .marimba,
            cueVolume: -0.0,
            pitchShift: -0.0,
            muteDuringCallsEnabled: false
        )
        XCTAssertEqual(zeroed.cueVolume, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.cueVolume.sign == .minus)
        XCTAssertEqual(zeroed.pitchShift, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.pitchShift.sign == .minus)

        let nonFinite = TopazSoundCuePreferencesSnapshot(
            cueTheme: .bell,
            cueVolume: .nan,
            pitchShift: .infinity,
            muteDuringCallsEnabled: true
        )
        XCTAssertEqual(nonFinite.cueVolume, 0.75, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.pitchShift, 0.0, accuracy: 0.0001)

        let negInfinity = TopazSoundCuePreferencesSnapshot(
            cueTheme: .chime,
            cueVolume: -.infinity,
            pitchShift: -.infinity,
            muteDuringCallsEnabled: true
        )
        XCTAssertEqual(negInfinity.cueVolume, 0.75, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.pitchShift, 0.0, accuracy: 0.0001)
    }

    func testEffectiveCueGainAndPlaybackGuards() {
        let bell = TopazSoundCuePreferencesSnapshot(
            cueTheme: .bell,
            cueVolume: 1.0,
            pitchShift: 1.0,
            muteDuringCallsEnabled: true
        )
        XCTAssertEqual(bell.effectiveCueGain(intensity: 0.0, isCallActive: false), 0.54, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: 2.0, isCallActive: false), 1.08, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: .infinity, isCallActive: false), 1.08, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: -.infinity, isCallActive: false), 0.54, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: .nan, isCallActive: false), 0.54, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: -0.0, isCallActive: false), 0.54, accuracy: 0.0001)
        XCTAssertEqual(bell.effectiveCueGain(intensity: 2.0, isCallActive: true), 0.0, accuracy: 0.0001)

        XCTAssertTrue(bell.shouldPlayCue(isCallActive: false, isSystemMuted: false))
        XCTAssertFalse(bell.shouldPlayCue(isCallActive: true, isSystemMuted: false))
        XCTAssertFalse(bell.shouldPlayCue(isCallActive: false, isSystemMuted: true))

        let muted = TopazSoundCuePreferencesSnapshot(
            cueTheme: .chime,
            cueVolume: 0.0,
            pitchShift: 0.0,
            muteDuringCallsEnabled: false
        )
        XCTAssertFalse(muted.shouldPlayCue(isCallActive: false, isSystemMuted: false))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = TopazSoundCuePreferencesSnapshot(
            cueTheme: .marimba,
            cueVolume: 0.6,
            pitchShift: -1.5,
            muteDuringCallsEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(TopazSoundCuePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidVolume = Data(#"{"cueTheme":"chime","cueVolume":1.5,"pitchShift":0.0,"muteDuringCallsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(TopazSoundCuePreferencesSnapshot.self, from: invalidVolume))

        let invalidPitch = Data(#"{"cueTheme":"chime","cueVolume":0.5,"pitchShift":6.0,"muteDuringCallsEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(TopazSoundCuePreferencesSnapshot.self, from: invalidPitch))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "TopazSoundCuePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsTopazSoundCuePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = TopazSoundCuePreferencesSnapshot(
            cueTheme: .bell,
            cueVolume: 0.85,
            pitchShift: 2.0,
            muteDuringCallsEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsTopazSoundCuePreferencesStore.defaultStorageKey)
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
        let store = InMemoryTopazSoundCuePreferencesStore()
        let controller = TopazSoundCuePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setCueTheme(.marimba)
        controller.setCueVolume(0.55)
        controller.setPitchShift(1.5)
        controller.setMuteDuringCallsEnabled(false)

        XCTAssertEqual(controller.snapshot.cueTheme, .marimba)
        XCTAssertEqual(controller.snapshot.cueVolume, 0.55, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.pitchShift, 1.5, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.muteDuringCallsEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setCueVolume(0.2)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.cueVolume, 0.55, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
