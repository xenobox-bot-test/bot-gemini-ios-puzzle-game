import XCTest
@testable import PuzzleGameCore

final class BrecciaHintPulsePreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = BrecciaHintPulsePreferencesSnapshot.default
        XCTAssertEqual(snapshot.waveform, .sine)
        XCTAssertEqual(snapshot.pulseSpeedHz, 1.2, accuracy: 0.0001)
        XCTAssertEqual(snapshot.glowIntensity, 0.6, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectReduceMotionEnabled)

        let clampedLow = BrecciaHintPulsePreferencesSnapshot(
            waveform: .triangle,
            pulseSpeedHz: -0.0,
            glowIntensity: 0.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertEqual(clampedLow.pulseSpeedHz, 0.5, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.glowIntensity, 0.1, accuracy: 0.0001)

        let nonFinite = BrecciaHintPulsePreferencesSnapshot(
            waveform: .stepped,
            pulseSpeedHz: .nan,
            glowIntensity: .infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.pulseSpeedHz, 1.2, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.glowIntensity, 0.6, accuracy: 0.0001)

        let negInfinity = BrecciaHintPulsePreferencesSnapshot(
            waveform: .sine,
            pulseSpeedHz: -.infinity,
            glowIntensity: -.infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.pulseSpeedHz, 1.2, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.glowIntensity, 0.6, accuracy: 0.0001)
    }

    func testEffectiveSpeedAndGlowGuards() {
        let stepped = BrecciaHintPulsePreferencesSnapshot(
            waveform: .stepped,
            pulseSpeedHz: 1.5,
            glowIntensity: 0.5,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(stepped.effectivePulseSpeedHz(isReduceMotionActive: false), 1.5, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectivePulseSpeedHz(isReduceMotionActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectivePulseSpeedHz(isReduceMotionActive: true).sign, .plus)

        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: 0.0), 0.385, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: 30.0), 0.55, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: .infinity), 0.55, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: -.infinity), 0.385, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: .nan), 0.385, accuracy: 0.0001)
        XCTAssertEqual(stepped.effectiveGlowIntensity(idleSeconds: -0.0), 0.385, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = BrecciaHintPulsePreferencesSnapshot(
            waveform: .triangle,
            pulseSpeedHz: 2.0,
            glowIntensity: 0.8,
            respectReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(BrecciaHintPulsePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidSpeed = Data(#"{"waveform":"sine","pulseSpeedHz":5.0,"glowIntensity":0.6,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(BrecciaHintPulsePreferencesSnapshot.self, from: invalidSpeed))

        let invalidGlow = Data(#"{"waveform":"sine","pulseSpeedHz":1.2,"glowIntensity":1.5,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(BrecciaHintPulsePreferencesSnapshot.self, from: invalidGlow))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "BrecciaHintPulsePreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsBrecciaHintPulsePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = BrecciaHintPulsePreferencesSnapshot(
            waveform: .stepped,
            pulseSpeedHz: 2.5,
            glowIntensity: 0.9,
            respectReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsBrecciaHintPulsePreferencesStore.defaultStorageKey)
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
        let store = InMemoryBrecciaHintPulsePreferencesStore()
        let controller = BrecciaHintPulsePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setWaveform(.stepped)
        controller.setPulseSpeedHz(2.4)
        controller.setGlowIntensity(0.85)
        controller.setRespectReduceMotionEnabled(false)

        XCTAssertEqual(controller.snapshot.waveform, .stepped)
        XCTAssertEqual(controller.snapshot.pulseSpeedHz, 2.4, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.glowIntensity, 0.85, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setPulseSpeedHz(1.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.pulseSpeedHz, 2.4, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
