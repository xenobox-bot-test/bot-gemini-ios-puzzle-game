import XCTest
@testable import PuzzleGameCore

final class TourmalineTileGlowPreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = TourmalineTileGlowPreferencesSnapshot.default
        XCTAssertEqual(snapshot.glowStyle, .halo)
        XCTAssertEqual(snapshot.glowRadius, 10.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.brightnessBoost, 0.2, accuracy: 0.0001)
        XCTAssertTrue(snapshot.dimWhenIdleEnabled)

        let zeroed = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .soft,
            glowRadius: -0.0,
            brightnessBoost: -0.0,
            dimWhenIdleEnabled: false
        )
        XCTAssertEqual(zeroed.glowRadius, 2.0, accuracy: 0.0001)
        XCTAssertEqual(zeroed.brightnessBoost, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.brightnessBoost.sign == .minus)

        let nonFinite = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .prism,
            glowRadius: .nan,
            brightnessBoost: .infinity,
            dimWhenIdleEnabled: true
        )
        XCTAssertEqual(nonFinite.glowRadius, 10.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.brightnessBoost, 0.2, accuracy: 0.0001)

        let negInfinity = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .halo,
            glowRadius: -.infinity,
            brightnessBoost: -.infinity,
            dimWhenIdleEnabled: true
        )
        XCTAssertEqual(negInfinity.glowRadius, 10.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.brightnessBoost, 0.2, accuracy: 0.0001)
    }

    func testEffectiveRadiusAndBrightnessGuards() {
        let prism = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .prism,
            glowRadius: 10.0,
            brightnessBoost: 0.4,
            dimWhenIdleEnabled: true
        )
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: 0.0, isIdle: false), 5.75, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: 2.0, isIdle: false), 11.5, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: .infinity, isIdle: false), 11.5, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: -.infinity, isIdle: false), 5.75, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: .nan, isIdle: false), 5.75, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: -0.0, isIdle: false), 5.75, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveGlowRadius(powerLevel: 2.0, isIdle: true), 6.9, accuracy: 0.0001)

        XCTAssertEqual(prism.effectiveBrightness(isIdle: false, isHighContrastActive: false), 0.4, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveBrightness(isIdle: true, isHighContrastActive: false), 0.2, accuracy: 0.0001)
        XCTAssertEqual(prism.effectiveBrightness(isIdle: false, isHighContrastActive: true), 0.28, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .soft,
            glowRadius: 14.0,
            brightnessBoost: 0.3,
            dimWhenIdleEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(TourmalineTileGlowPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidRadius = Data(#"{"glowStyle":"halo","glowRadius":30.0,"brightnessBoost":0.2,"dimWhenIdleEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(TourmalineTileGlowPreferencesSnapshot.self, from: invalidRadius))

        let invalidBoost = Data(#"{"glowStyle":"halo","glowRadius":10.0,"brightnessBoost":0.9,"dimWhenIdleEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(TourmalineTileGlowPreferencesSnapshot.self, from: invalidBoost))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "TourmalineTileGlowPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsTourmalineTileGlowPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = TourmalineTileGlowPreferencesSnapshot(
            glowStyle: .prism,
            glowRadius: 18.0,
            brightnessBoost: 0.35,
            dimWhenIdleEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsTourmalineTileGlowPreferencesStore.defaultStorageKey)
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
        let store = InMemoryTourmalineTileGlowPreferencesStore()
        let controller = TourmalineTileGlowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setGlowStyle(.prism)
        controller.setGlowRadius(16.0)
        controller.setBrightnessBoost(0.45)
        controller.setDimWhenIdleEnabled(false)

        XCTAssertEqual(controller.snapshot.glowStyle, .prism)
        XCTAssertEqual(controller.snapshot.glowRadius, 16.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.brightnessBoost, 0.45, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.dimWhenIdleEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setGlowRadius(6.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.glowRadius, 16.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
