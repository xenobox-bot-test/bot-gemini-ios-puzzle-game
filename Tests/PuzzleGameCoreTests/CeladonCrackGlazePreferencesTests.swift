import XCTest
@testable import PuzzleGameCore

final class CeladonCrackGlazePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(CeladonCrackGlazeBounds.clampCrackleDensity(-0.4), 0.0)
        XCTAssertEqual(CeladonCrackGlazeBounds.clampCrackleDensity(1.6), 1.0)
        XCTAssertEqual(
            CeladonCrackGlazeBounds.clampCrackleDensity(.nan),
            CeladonCrackGlazeBounds.defaultCrackleDensity
        )
        XCTAssertEqual(
            CeladonCrackGlazeBounds.clampCrackleDensity(.infinity),
            CeladonCrackGlazeBounds.defaultCrackleDensity
        )
        XCTAssertFalse(CeladonCrackGlazeBounds.clampCrackleDensity(-0.0).sign == .minus)

        XCTAssertEqual(CeladonCrackGlazeBounds.clampKilnGloss(-0.2), 0.0)
        XCTAssertEqual(CeladonCrackGlazeBounds.clampKilnGloss(2.2), 1.0)
        XCTAssertEqual(
            CeladonCrackGlazeBounds.clampKilnGloss(.nan),
            CeladonCrackGlazeBounds.defaultKilnGloss
        )
        XCTAssertFalse(CeladonCrackGlazeBounds.clampKilnGloss(-0.0).sign == .minus)
    }

    func testCrackleVisibilityAndSpecularSheenGuards() {
        let enabled = CeladonCrackGlazePreferencesSnapshot(
            glazeTint: .mist,
            crackleDensity: 0.7,
            kilnGloss: 0.8,
            crazingAccentEnabled: true
        )
        XCTAssertEqual(enabled.crackleVisibility(zoomScale: 0.0), 0.0)
        XCTAssertEqual(enabled.crackleVisibility(zoomScale: -1.0), 0.0)
        XCTAssertEqual(enabled.crackleVisibility(zoomScale: .nan), 0.0)
        XCTAssertEqual(enabled.crackleVisibility(zoomScale: .infinity), 0.0)
        XCTAssertGreaterThan(
            enabled.crackleVisibility(zoomScale: 4.0),
            enabled.crackleVisibility(zoomScale: 0.5)
        )
        XCTAssertEqual(
            enabled.crackleVisibility(zoomScale: 4.0),
            enabled.crackleVisibility(zoomScale: 12.0),
            accuracy: 0.0001
        )

        var disabled = enabled
        disabled.crazingAccentEnabled = false
        XCTAssertEqual(disabled.crackleVisibility(zoomScale: 2.0), 0.0)

        XCTAssertEqual(enabled.specularSheen(viewingAngleDegrees: .nan), 0.0)
        XCTAssertEqual(enabled.specularSheen(viewingAngleDegrees: .infinity), 0.0)
        XCTAssertGreaterThan(
            enabled.specularSheen(viewingAngleDegrees: 85.0),
            enabled.specularSheen(viewingAngleDegrees: 5.0)
        )
        XCTAssertEqual(
            enabled.specularSheen(viewingAngleDegrees: -45.0),
            enabled.specularSheen(viewingAngleDegrees: 45.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            enabled.specularSheen(viewingAngleDegrees: -120.0),
            enabled.specularSheen(viewingAngleDegrees: 90.0),
            accuracy: 0.0001
        )
        XCTAssertGreaterThan(
            enabled.specularSheen(viewingAngleDegrees: -45.0),
            enabled.specularSheen(viewingAngleDegrees: 0.0)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = CeladonCrackGlazePreferencesSnapshot(
            glazeTint: .pine,
            crackleDensity: 0.55,
            kilnGloss: 0.22,
            crazingAccentEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(CeladonCrackGlazePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidDensity = Data(
            #"{"glazeTint":"jade","crackleDensity":1.4,"kilnGloss":0.5,"crazingAccentEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(CeladonCrackGlazePreferencesSnapshot.self, from: invalidDensity)
        )

        let invalidGloss = Data(
            #"{"glazeTint":"jade","crackleDensity":0.5,"kilnGloss":-0.1,"crazingAccentEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(CeladonCrackGlazePreferencesSnapshot.self, from: invalidGloss)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "CeladonCrackGlazeTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsCeladonCrackGlazePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = CeladonCrackGlazePreferencesSnapshot(
            glazeTint: .mist,
            crackleDensity: 0.35,
            kilnGloss: 0.85,
            crazingAccentEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsCeladonCrackGlazePreferencesStore.defaultStorageKey)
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
        let store = InMemoryCeladonCrackGlazePreferencesStore()
        let controller = CeladonCrackGlazePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setGlazeTint(.pine)
        controller.setCrackleDensity(0.75)
        controller.setKilnGloss(0.45)
        controller.setCrazingAccentEnabled(false)
        XCTAssertEqual(controller.snapshot.glazeTint, .pine)
        XCTAssertEqual(controller.snapshot.crackleDensity, 0.75, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.kilnGloss, 0.45, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.crazingAccentEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setGlazeTint(.mist)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.glazeTint, .pine)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
