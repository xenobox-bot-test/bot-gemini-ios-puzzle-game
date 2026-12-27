import XCTest
@testable import PuzzleGameCore

final class KomatiiteBoardShadowPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = KomatiiteBoardShadowPreferencesSnapshot.default
        XCTAssertEqual(snapshot.shadowStyle, .soft)
        XCTAssertEqual(snapshot.blurRadius, 8.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.opacity, 0.35, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectHighContrastEnabled)

        let clampedLow = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .crisp,
            blurRadius: -0.0,
            opacity: -0.0,
            respectHighContrastEnabled: false
        )
        XCTAssertEqual(clampedLow.blurRadius, 0.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.blurRadius.sign, .plus)
        XCTAssertEqual(clampedLow.opacity, 0.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.opacity.sign, .plus)

        let nonFinite = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .layered,
            blurRadius: .nan,
            opacity: .infinity,
            respectHighContrastEnabled: true
        )
        XCTAssertEqual(nonFinite.blurRadius, 8.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.opacity, 0.35, accuracy: 0.0001)

        let negInfinity = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .soft,
            blurRadius: -.infinity,
            opacity: -.infinity,
            respectHighContrastEnabled: true
        )
        XCTAssertEqual(negInfinity.blurRadius, 8.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.opacity, 0.35, accuracy: 0.0001)
    }

    func testEffectiveBlurAndOpacityGuards() {
        let layered = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .layered,
            blurRadius: 12.0,
            opacity: 0.5,
            respectHighContrastEnabled: true
        )
        XCTAssertEqual(layered.effectiveBlurRadius(isHighContrastActive: false), 15.0, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveBlurRadius(isHighContrastActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveBlurRadius(isHighContrastActive: true).sign, .plus)

        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: 0.0), 0.3, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: 1.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: .infinity), 0.5, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: -.infinity), 0.3, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: .nan), 0.4, accuracy: 0.0001)
        XCTAssertEqual(layered.effectiveOpacity(ambientLevel: -0.0), 0.3, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .crisp,
            blurRadius: 10.0,
            opacity: 0.6,
            respectHighContrastEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(KomatiiteBoardShadowPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidBlur = Data(#"{"shadowStyle":"soft","blurRadius":40.0,"opacity":0.35,"respectHighContrastEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(KomatiiteBoardShadowPreferencesSnapshot.self, from: invalidBlur))

        let invalidOpacity = Data(#"{"shadowStyle":"soft","blurRadius":8.0,"opacity":1.5,"respectHighContrastEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(KomatiiteBoardShadowPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "KomatiiteBoardShadowPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsKomatiiteBoardShadowPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = KomatiiteBoardShadowPreferencesSnapshot(
            shadowStyle: .layered,
            blurRadius: 16.0,
            opacity: 0.75,
            respectHighContrastEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsKomatiiteBoardShadowPreferencesStore.defaultStorageKey)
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
        let store = InMemoryKomatiiteBoardShadowPreferencesStore()
        let controller = KomatiiteBoardShadowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setShadowStyle(.layered)
        controller.setBlurRadius(14.0)
        controller.setOpacity(0.7)
        controller.setRespectHighContrastEnabled(false)

        XCTAssertEqual(controller.snapshot.shadowStyle, .layered)
        XCTAssertEqual(controller.snapshot.blurRadius, 14.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.opacity, 0.7, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectHighContrastEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBlurRadius(4.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.blurRadius, 14.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
