import XCTest
@testable import PuzzleGameCore

final class ObsidianEdgeGlowPreferencesTests: XCTestCase {
    func testBoundsClampAndNonFiniteFallback() {
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampGlowRadiusPoints(0.2),
            ObsidianEdgeGlowBounds.minGlowRadiusPoints
        )
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampGlowRadiusPoints(40.0),
            ObsidianEdgeGlowBounds.maxGlowRadiusPoints
        )
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampGlowRadiusPoints(.nan),
            ObsidianEdgeGlowBounds.defaultGlowRadiusPoints
        )
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampGlowRadiusPoints(.infinity),
            ObsidianEdgeGlowBounds.defaultGlowRadiusPoints
        )

        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampPulseRateHz(0.01),
            ObsidianEdgeGlowBounds.minPulseRateHz
        )
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampPulseRateHz(5.0),
            ObsidianEdgeGlowBounds.maxPulseRateHz
        )
        XCTAssertEqual(
            ObsidianEdgeGlowBounds.clampPulseRateHz(.nan),
            ObsidianEdgeGlowBounds.defaultPulseRateHz
        )
    }

    func testOpacityAndBlurRadiusGuards() {
        let pulsing = ObsidianEdgeGlowPreferencesSnapshot(
            tintMode: .amethyst,
            glowRadiusPoints: 10.0,
            pulseRateHz: 1.0,
            reducedMotionOverrideEnabled: false
        )
        XCTAssertEqual(pulsing.instantaneousOpacity(elapsedSeconds: -1.0, comboLevel: 2), 0.0)
        XCTAssertEqual(pulsing.instantaneousOpacity(elapsedSeconds: .nan, comboLevel: 2), 0.0)
        XCTAssertEqual(pulsing.instantaneousOpacity(elapsedSeconds: .infinity, comboLevel: 2), 0.0)
        XCTAssertGreaterThan(
            pulsing.instantaneousOpacity(elapsedSeconds: 0.25, comboLevel: 1),
            pulsing.instantaneousOpacity(elapsedSeconds: 0.75, comboLevel: 1)
        )

        var reduced = pulsing
        reduced.reducedMotionOverrideEnabled = true
        XCTAssertEqual(
            reduced.instantaneousOpacity(elapsedSeconds: 0.0, comboLevel: 3),
            reduced.instantaneousOpacity(elapsedSeconds: 0.5, comboLevel: 3),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            reduced.instantaneousOpacity(elapsedSeconds: .nan, comboLevel: 10),
            reduced.instantaneousOpacity(elapsedSeconds: 1.0, comboLevel: 99),
            accuracy: 0.0001
        )

        XCTAssertEqual(pulsing.effectiveBlurRadius(deviceScale: 0.0), 0.0)
        XCTAssertEqual(pulsing.effectiveBlurRadius(deviceScale: -2.0), 0.0)
        XCTAssertEqual(pulsing.effectiveBlurRadius(deviceScale: .nan), 0.0)
        XCTAssertEqual(pulsing.effectiveBlurRadius(deviceScale: -.infinity), 0.0)
        XCTAssertFalse(pulsing.effectiveBlurRadius(deviceScale: -0.0).sign == .minus)
        XCTAssertEqual(
            pulsing.effectiveBlurRadius(deviceScale: .infinity),
            pulsing.effectiveBlurRadius(deviceScale: ObsidianEdgeGlowBounds.maxDeviceScale),
            accuracy: 0.0001
        )
        XCTAssertGreaterThan(
            pulsing.effectiveBlurRadius(deviceScale: 3.0),
            pulsing.effectiveBlurRadius(deviceScale: 1.0)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = ObsidianEdgeGlowPreferencesSnapshot(
            tintMode: .cobalt,
            glowRadiusPoints: 12.5,
            pulseRateHz: 1.2,
            reducedMotionOverrideEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(ObsidianEdgeGlowPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidRadius = Data(
            #"{"tintMode":"onyx","glowRadiusPoints":30.0,"pulseRateHz":0.6,"reducedMotionOverrideEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ObsidianEdgeGlowPreferencesSnapshot.self, from: invalidRadius)
        )

        let invalidPulse = Data(
            #"{"tintMode":"onyx","glowRadiusPoints":8.0,"pulseRateHz":0.0,"reducedMotionOverrideEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ObsidianEdgeGlowPreferencesSnapshot.self, from: invalidPulse)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "ObsidianEdgeGlowTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsObsidianEdgeGlowPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ObsidianEdgeGlowPreferencesSnapshot(
            tintMode: .amethyst,
            glowRadiusPoints: 16.0,
            pulseRateHz: 1.4,
            reducedMotionOverrideEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsObsidianEdgeGlowPreferencesStore.defaultStorageKey)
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
        let store = InMemoryObsidianEdgeGlowPreferencesStore()
        let controller = ObsidianEdgeGlowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setTintMode(.cobalt)
        controller.setGlowRadiusPoints(14.0)
        controller.setPulseRateHz(1.5)
        controller.setReducedMotionOverrideEnabled(true)
        XCTAssertEqual(controller.snapshot.tintMode, .cobalt)
        XCTAssertEqual(controller.snapshot.glowRadiusPoints, 14.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.pulseRateHz, 1.5, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.reducedMotionOverrideEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setTintMode(.amethyst)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.tintMode, .cobalt)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
