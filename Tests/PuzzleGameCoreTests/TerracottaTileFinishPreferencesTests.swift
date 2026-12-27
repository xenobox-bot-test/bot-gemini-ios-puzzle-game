import XCTest
@testable import PuzzleGameCore

final class TerracottaTileFinishPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(TerracottaTileFinishBounds.clampGrainRoughness(-0.5), 0.0)
        XCTAssertEqual(TerracottaTileFinishBounds.clampGrainRoughness(1.8), 1.0)
        XCTAssertEqual(
            TerracottaTileFinishBounds.clampGrainRoughness(.nan),
            TerracottaTileFinishBounds.defaultGrainRoughness
        )
        XCTAssertEqual(
            TerracottaTileFinishBounds.clampGrainRoughness(.infinity),
            TerracottaTileFinishBounds.defaultGrainRoughness
        )
        XCTAssertFalse(TerracottaTileFinishBounds.clampGrainRoughness(-0.0).sign == .minus)

        XCTAssertEqual(TerracottaTileFinishBounds.clampRimGlazeSheen(-0.2), 0.0)
        XCTAssertEqual(TerracottaTileFinishBounds.clampRimGlazeSheen(2.0), 1.0)
        XCTAssertEqual(
            TerracottaTileFinishBounds.clampRimGlazeSheen(.nan),
            TerracottaTileFinishBounds.defaultRimGlazeSheen
        )
        XCTAssertFalse(TerracottaTileFinishBounds.clampRimGlazeSheen(-0.0).sign == .minus)
    }

    func testPatinaFactorAndHighlightOpacityGuards() {
        let enabled = TerracottaTileFinishPreferencesSnapshot(
            clayTone: .ochre,
            grainRoughness: 0.6,
            rimGlazeSheen: 0.8,
            wearPatinaEnabled: true
        )
        XCTAssertEqual(enabled.patinaFactor(moveCount: -10), 0.0)
        XCTAssertEqual(enabled.patinaFactor(moveCount: 0), 0.0)
        XCTAssertGreaterThan(enabled.patinaFactor(moveCount: 250), 0.0)
        XCTAssertEqual(
            enabled.patinaFactor(moveCount: 500),
            enabled.patinaFactor(moveCount: 9999)
        )

        var disabled = enabled
        disabled.wearPatinaEnabled = false
        XCTAssertEqual(disabled.patinaFactor(moveCount: 250), 0.0)

        XCTAssertEqual(enabled.surfaceHighlightOpacity(lightAngleDegrees: .nan), 0.0)
        XCTAssertEqual(enabled.surfaceHighlightOpacity(lightAngleDegrees: .infinity), 0.0)
        XCTAssertGreaterThan(
            enabled.surfaceHighlightOpacity(lightAngleDegrees: 0.0),
            enabled.surfaceHighlightOpacity(lightAngleDegrees: 80.0)
        )
        XCTAssertEqual(
            enabled.surfaceHighlightOpacity(lightAngleDegrees: -45.0),
            enabled.surfaceHighlightOpacity(lightAngleDegrees: 45.0),
            accuracy: 0.0001
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = TerracottaTileFinishPreferencesSnapshot(
            clayTone: .slate,
            grainRoughness: 0.72,
            rimGlazeSheen: 0.15,
            wearPatinaEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(TerracottaTileFinishPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidRoughness = Data(
            #"{"clayTone":"sienna","grainRoughness":1.5,"rimGlazeSheen":0.3,"wearPatinaEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TerracottaTileFinishPreferencesSnapshot.self, from: invalidRoughness)
        )

        let invalidSheen = Data(
            #"{"clayTone":"sienna","grainRoughness":0.4,"rimGlazeSheen":-0.1,"wearPatinaEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TerracottaTileFinishPreferencesSnapshot.self, from: invalidSheen)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "TerracottaTileFinishTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsTerracottaTileFinishPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = TerracottaTileFinishPreferencesSnapshot(
            clayTone: .ochre,
            grainRoughness: 0.25,
            rimGlazeSheen: 0.9,
            wearPatinaEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsTerracottaTileFinishPreferencesStore.defaultStorageKey)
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
        let store = InMemoryTerracottaTileFinishPreferencesStore()
        let controller = TerracottaTileFinishPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setClayTone(.slate)
        controller.setGrainRoughness(0.8)
        controller.setRimGlazeSheen(0.55)
        controller.setWearPatinaEnabled(false)
        XCTAssertEqual(controller.snapshot.clayTone, .slate)
        XCTAssertEqual(controller.snapshot.grainRoughness, 0.8, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.rimGlazeSheen, 0.55, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.wearPatinaEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setClayTone(.ochre)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.clayTone, .slate)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
