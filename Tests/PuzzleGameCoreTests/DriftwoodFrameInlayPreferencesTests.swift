import XCTest
@testable import PuzzleGameCore

final class DriftwoodFrameInlayPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            DriftwoodFrameInlayBounds.clampInlayWidthPoints(0.2),
            DriftwoodFrameInlayBounds.minInlayWidthPoints
        )
        XCTAssertEqual(
            DriftwoodFrameInlayBounds.clampInlayWidthPoints(32.0),
            DriftwoodFrameInlayBounds.maxInlayWidthPoints
        )
        XCTAssertEqual(
            DriftwoodFrameInlayBounds.clampInlayWidthPoints(.nan),
            DriftwoodFrameInlayBounds.defaultInlayWidthPoints
        )
        XCTAssertEqual(
            DriftwoodFrameInlayBounds.clampInlayWidthPoints(.infinity),
            DriftwoodFrameInlayBounds.defaultInlayWidthPoints
        )

        XCTAssertEqual(DriftwoodFrameInlayBounds.clampBevelSoftness(-0.2), 0.0)
        XCTAssertEqual(DriftwoodFrameInlayBounds.clampBevelSoftness(1.8), 1.0)
        XCTAssertEqual(
            DriftwoodFrameInlayBounds.clampBevelSoftness(.nan),
            DriftwoodFrameInlayBounds.defaultBevelSoftness
        )
        XCTAssertFalse(DriftwoodFrameInlayBounds.clampBevelSoftness(-0.0).sign == .minus)
    }

    func testBorderWidthAndPinHighlightGuards() {
        let withPins = DriftwoodFrameInlayPreferencesSnapshot(
            grainPalette: .cedar,
            inlayWidthPoints: 14.0,
            bevelSoftness: 0.2,
            cornerBrassPinsEnabled: true
        )
        XCTAssertEqual(withPins.effectiveBorderWidth(boardDimensionPoints: 0.0), 0.0)
        XCTAssertEqual(withPins.effectiveBorderWidth(boardDimensionPoints: -100.0), 0.0)
        XCTAssertEqual(withPins.effectiveBorderWidth(boardDimensionPoints: .nan), 0.0)
        XCTAssertEqual(withPins.effectiveBorderWidth(boardDimensionPoints: .infinity), 0.0)
        XCTAssertLessThanOrEqual(withPins.effectiveBorderWidth(boardDimensionPoints: 120.0), 6.0)
        XCTAssertGreaterThan(
            withPins.effectiveBorderWidth(boardDimensionPoints: 400.0),
            withPins.effectiveBorderWidth(boardDimensionPoints: 120.0)
        )

        XCTAssertEqual(withPins.pinHighlightOpacity(lightIntensity: .nan), 0.0)
        XCTAssertEqual(withPins.pinHighlightOpacity(lightIntensity: .infinity), 0.0)
        XCTAssertEqual(withPins.pinHighlightOpacity(lightIntensity: -0.5), 0.0)
        XCTAssertGreaterThan(withPins.pinHighlightOpacity(lightIntensity: 0.8), 0.0)

        var withoutPins = withPins
        withoutPins.cornerBrassPinsEnabled = false
        XCTAssertEqual(withoutPins.pinHighlightOpacity(lightIntensity: 0.8), 0.0)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = DriftwoodFrameInlayPreferencesSnapshot(
            grainPalette: .weathered,
            inlayWidthPoints: 6.5,
            bevelSoftness: 0.7,
            cornerBrassPinsEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(DriftwoodFrameInlayPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidWidth = Data(
            #"{"grainPalette":"cedar","inlayWidthPoints":20.0,"bevelSoftness":0.3,"cornerBrassPinsEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(DriftwoodFrameInlayPreferencesSnapshot.self, from: invalidWidth)
        )

        let invalidSoftness = Data(
            #"{"grainPalette":"cedar","inlayWidthPoints":4.0,"bevelSoftness":-0.1,"cornerBrassPinsEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(DriftwoodFrameInlayPreferencesSnapshot.self, from: invalidSoftness)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "DriftwoodFrameInlayTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsDriftwoodFrameInlayPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = DriftwoodFrameInlayPreferencesSnapshot(
            grainPalette: .birch,
            inlayWidthPoints: 9.0,
            bevelSoftness: 0.55,
            cornerBrassPinsEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsDriftwoodFrameInlayPreferencesStore.defaultStorageKey)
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
        let store = InMemoryDriftwoodFrameInlayPreferencesStore()
        let controller = DriftwoodFrameInlayPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setGrainPalette(.weathered)
        controller.setInlayWidthPoints(11.0)
        controller.setBevelSoftness(0.8)
        controller.setCornerBrassPinsEnabled(false)
        XCTAssertEqual(controller.snapshot.grainPalette, .weathered)
        XCTAssertEqual(controller.snapshot.inlayWidthPoints, 11.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.bevelSoftness, 0.8, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.cornerBrassPinsEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setGrainPalette(.birch)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.grainPalette, .weathered)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
