import XCTest
@testable import PuzzleGameCore

final class AlabasterHaloDimmerPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(AlabasterHaloDimmerBounds.clampHaloOpacity(-0.2), 0.0)
        XCTAssertEqual(AlabasterHaloDimmerBounds.clampHaloOpacity(1.4), 1.0)
        XCTAssertEqual(
            AlabasterHaloDimmerBounds.clampHaloOpacity(.nan),
            AlabasterHaloDimmerBounds.defaultHaloOpacity
        )
        XCTAssertEqual(
            AlabasterHaloDimmerBounds.clampHaloOpacity(.infinity),
            AlabasterHaloDimmerBounds.defaultHaloOpacity
        )
        XCTAssertFalse(AlabasterHaloDimmerBounds.clampHaloOpacity(-0.0).sign == .minus)

        XCTAssertEqual(
            AlabasterHaloDimmerBounds.clampDimmerFadeSeconds(0.02),
            AlabasterHaloDimmerBounds.minDimmerFadeSeconds
        )
        XCTAssertEqual(
            AlabasterHaloDimmerBounds.clampDimmerFadeSeconds(5.0),
            AlabasterHaloDimmerBounds.maxDimmerFadeSeconds
        )
        XCTAssertEqual(
            AlabasterHaloDimmerBounds.clampDimmerFadeSeconds(.nan),
            AlabasterHaloDimmerBounds.defaultDimmerFadeSeconds
        )
    }

    func testEffectiveHaloOpacityAndFocusContrastGuards() {
        let autoDim = AlabasterHaloDimmerPreferencesSnapshot(
            warmthTone: .frost,
            haloOpacity: 0.8,
            dimmerFadeSeconds: 1.0,
            autoDimIdleEnabled: true
        )
        XCTAssertEqual(autoDim.effectiveHaloOpacity(idleSeconds: -0.5), 0.0)
        XCTAssertEqual(autoDim.effectiveHaloOpacity(idleSeconds: .nan), 0.0)
        XCTAssertEqual(autoDim.effectiveHaloOpacity(idleSeconds: .infinity), 0.0)
        XCTAssertGreaterThan(
            autoDim.effectiveHaloOpacity(idleSeconds: 0.0),
            autoDim.effectiveHaloOpacity(idleSeconds: 1.0)
        )
        XCTAssertEqual(
            autoDim.effectiveHaloOpacity(idleSeconds: 1.0),
            autoDim.effectiveHaloOpacity(idleSeconds: 10.0),
            accuracy: 0.0001
        )

        var steady = autoDim
        steady.autoDimIdleEnabled = false
        XCTAssertEqual(
            steady.effectiveHaloOpacity(idleSeconds: 0.0),
            steady.effectiveHaloOpacity(idleSeconds: 5.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            steady.effectiveHaloOpacity(idleSeconds: -2.0),
            steady.effectiveHaloOpacity(idleSeconds: 0.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            steady.effectiveHaloOpacity(idleSeconds: .nan),
            steady.effectiveHaloOpacity(idleSeconds: 0.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            steady.effectiveHaloOpacity(idleSeconds: .infinity),
            steady.effectiveHaloOpacity(idleSeconds: 0.0),
            accuracy: 0.0001
        )

        XCTAssertEqual(autoDim.focusRingContrast(ambientBrightness: .nan), 0.0)
        XCTAssertEqual(autoDim.focusRingContrast(ambientBrightness: .infinity), 0.0)
        XCTAssertGreaterThan(
            autoDim.focusRingContrast(ambientBrightness: 0.1),
            autoDim.focusRingContrast(ambientBrightness: 0.9)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = AlabasterHaloDimmerPreferencesSnapshot(
            warmthTone: .candle,
            haloOpacity: 0.62,
            dimmerFadeSeconds: 1.5,
            autoDimIdleEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(AlabasterHaloDimmerPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidOpacity = Data(
            #"{"warmthTone":"ivory","haloOpacity":1.5,"dimmerFadeSeconds":0.8,"autoDimIdleEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(AlabasterHaloDimmerPreferencesSnapshot.self, from: invalidOpacity)
        )

        let invalidFade = Data(
            #"{"warmthTone":"ivory","haloOpacity":0.5,"dimmerFadeSeconds":0.05,"autoDimIdleEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(AlabasterHaloDimmerPreferencesSnapshot.self, from: invalidFade)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "AlabasterHaloDimmerTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsAlabasterHaloDimmerPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = AlabasterHaloDimmerPreferencesSnapshot(
            warmthTone: .frost,
            haloOpacity: 0.72,
            dimmerFadeSeconds: 2.0,
            autoDimIdleEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsAlabasterHaloDimmerPreferencesStore.defaultStorageKey)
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
        let store = InMemoryAlabasterHaloDimmerPreferencesStore()
        let controller = AlabasterHaloDimmerPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setWarmthTone(.candle)
        controller.setHaloOpacity(0.9)
        controller.setDimmerFadeSeconds(1.8)
        controller.setAutoDimIdleEnabled(false)
        XCTAssertEqual(controller.snapshot.warmthTone, .candle)
        XCTAssertEqual(controller.snapshot.haloOpacity, 0.9, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.dimmerFadeSeconds, 1.8, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.autoDimIdleEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setWarmthTone(.frost)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.warmthTone, .candle)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
