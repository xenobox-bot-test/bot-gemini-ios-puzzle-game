import XCTest
@testable import PuzzleGameCore

final class GarnetComboMeterPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = GarnetComboMeterPreferencesSnapshot.default
        XCTAssertEqual(snapshot.meterStyle, .segmented)
        XCTAssertEqual(snapshot.fillSpeed, 1.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.decayDelay, 2.5, accuracy: 0.0001)
        XCTAssertTrue(snapshot.glowOnMaxEnabled)

        let clampedLow = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .smooth,
            fillSpeed: -0.0,
            decayDelay: 0.0,
            glowOnMaxEnabled: false
        )
        XCTAssertEqual(clampedLow.fillSpeed, 0.5, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.decayDelay, 0.5, accuracy: 0.0001)

        let nonFinite = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .arc,
            fillSpeed: .nan,
            decayDelay: .infinity,
            glowOnMaxEnabled: true
        )
        XCTAssertEqual(nonFinite.fillSpeed, 1.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.decayDelay, 2.5, accuracy: 0.0001)

        let negInfinity = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .segmented,
            fillSpeed: -.infinity,
            decayDelay: -.infinity,
            glowOnMaxEnabled: true
        )
        XCTAssertEqual(negInfinity.fillSpeed, 1.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.decayDelay, 2.5, accuracy: 0.0001)
    }

    func testEffectiveFillRateAndGlowGuards() {
        let arc = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .arc,
            fillSpeed: 1.0,
            decayDelay: 2.5,
            glowOnMaxEnabled: true
        )
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: 0.0), 1.12, accuracy: 0.0001)
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: 10.0), 1.288, accuracy: 0.0001)
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: .infinity), 1.288, accuracy: 0.0001)
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: -.infinity), 1.12, accuracy: 0.0001)
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: .nan), 1.12, accuracy: 0.0001)
        XCTAssertEqual(arc.effectiveFillRate(comboLevel: -0.0), 1.12, accuracy: 0.0001)

        let maxed = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .arc,
            fillSpeed: 2.0,
            decayDelay: 2.5,
            glowOnMaxEnabled: true
        )
        XCTAssertEqual(maxed.effectiveFillRate(comboLevel: 50.0), 2.5, accuracy: 0.0001)

        XCTAssertTrue(arc.shouldGlow(comboLevel: 50.0, isReduceMotionActive: false))
        XCTAssertTrue(arc.shouldGlow(comboLevel: .infinity, isReduceMotionActive: false))
        XCTAssertFalse(arc.shouldGlow(comboLevel: 49.0, isReduceMotionActive: false))
        XCTAssertFalse(arc.shouldGlow(comboLevel: 50.0, isReduceMotionActive: true))
        XCTAssertFalse(arc.shouldGlow(comboLevel: -.infinity, isReduceMotionActive: false))
        XCTAssertFalse(arc.shouldGlow(comboLevel: .nan, isReduceMotionActive: false))
        XCTAssertFalse(arc.shouldGlow(comboLevel: -0.0, isReduceMotionActive: false))
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .smooth,
            fillSpeed: 1.5,
            decayDelay: 4.0,
            glowOnMaxEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(GarnetComboMeterPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidSpeed = Data(#"{"meterStyle":"segmented","fillSpeed":3.0,"decayDelay":2.5,"glowOnMaxEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(GarnetComboMeterPreferencesSnapshot.self, from: invalidSpeed))

        let invalidDelay = Data(#"{"meterStyle":"segmented","fillSpeed":1.0,"decayDelay":9.0,"glowOnMaxEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(GarnetComboMeterPreferencesSnapshot.self, from: invalidDelay))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "GarnetComboMeterPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsGarnetComboMeterPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = GarnetComboMeterPreferencesSnapshot(
            meterStyle: .arc,
            fillSpeed: 1.75,
            decayDelay: 5.0,
            glowOnMaxEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsGarnetComboMeterPreferencesStore.defaultStorageKey)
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
        let store = InMemoryGarnetComboMeterPreferencesStore()
        let controller = GarnetComboMeterPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setMeterStyle(.arc)
        controller.setFillSpeed(1.6)
        controller.setDecayDelay(3.5)
        controller.setGlowOnMaxEnabled(false)

        XCTAssertEqual(controller.snapshot.meterStyle, .arc)
        XCTAssertEqual(controller.snapshot.fillSpeed, 1.6, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.decayDelay, 3.5, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.glowOnMaxEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setFillSpeed(0.8)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.fillSpeed, 1.6, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
