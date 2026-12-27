import XCTest
@testable import PuzzleGameCore

final class MalachiteVeinOverlayPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(MalachiteVeinOverlayBounds.clampVeinOpacity(-0.3), 0.0)
        XCTAssertEqual(MalachiteVeinOverlayBounds.clampVeinOpacity(1.6), 1.0)
        XCTAssertEqual(
            MalachiteVeinOverlayBounds.clampVeinOpacity(.nan),
            MalachiteVeinOverlayBounds.defaultVeinOpacity
        )
        XCTAssertEqual(
            MalachiteVeinOverlayBounds.clampVeinOpacity(.infinity),
            MalachiteVeinOverlayBounds.defaultVeinOpacity
        )
        XCTAssertFalse(MalachiteVeinOverlayBounds.clampVeinOpacity(-0.0).sign == .minus)

        XCTAssertEqual(
            MalachiteVeinOverlayBounds.clampBandScale(0.1),
            MalachiteVeinOverlayBounds.minBandScale
        )
        XCTAssertEqual(
            MalachiteVeinOverlayBounds.clampBandScale(5.0),
            MalachiteVeinOverlayBounds.maxBandScale
        )
        XCTAssertEqual(
            MalachiteVeinOverlayBounds.clampBandScale(.nan),
            MalachiteVeinOverlayBounds.defaultBandScale
        )
    }

    func testOverlayOpacityAndPatternFrequencyGuards() {
        let shimmering = MalachiteVeinOverlayPreferencesSnapshot(
            bandStyle: .emerald,
            veinOpacity: 0.6,
            bandScale: 1.5,
            shimmerEnabled: true
        )
        XCTAssertEqual(shimmering.effectiveOverlayOpacity(elapsedSeconds: -0.5), 0.0)
        XCTAssertEqual(shimmering.effectiveOverlayOpacity(elapsedSeconds: .nan), 0.0)
        XCTAssertEqual(shimmering.effectiveOverlayOpacity(elapsedSeconds: .infinity), 0.0)
        XCTAssertGreaterThan(
            shimmering.effectiveOverlayOpacity(elapsedSeconds: 1.1),
            shimmering.effectiveOverlayOpacity(elapsedSeconds: 3.3)
        )

        var staticOverlay = shimmering
        staticOverlay.shimmerEnabled = false
        XCTAssertEqual(
            staticOverlay.effectiveOverlayOpacity(elapsedSeconds: 0.0),
            staticOverlay.effectiveOverlayOpacity(elapsedSeconds: 4.0),
            accuracy: 0.0001
        )

        XCTAssertEqual(shimmering.patternFrequency(tileSizePoints: 0.0), 0.0)
        XCTAssertEqual(shimmering.patternFrequency(tileSizePoints: -12.0), 0.0)
        XCTAssertEqual(shimmering.patternFrequency(tileSizePoints: .nan), 0.0)
        XCTAssertGreaterThan(
            shimmering.patternFrequency(tileSizePoints: 96.0),
            shimmering.patternFrequency(tileSizePoints: 48.0)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = MalachiteVeinOverlayPreferencesSnapshot(
            bandStyle: .deepForest,
            veinOpacity: 0.48,
            bandScale: 1.8,
            shimmerEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(MalachiteVeinOverlayPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidOpacity = Data(
            #"{"bandStyle":"viridian","veinOpacity":1.5,"bandScale":1.2,"shimmerEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(MalachiteVeinOverlayPreferencesSnapshot.self, from: invalidOpacity)
        )

        let invalidScale = Data(
            #"{"bandStyle":"viridian","veinOpacity":0.3,"bandScale":0.1,"shimmerEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(MalachiteVeinOverlayPreferencesSnapshot.self, from: invalidScale)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "MalachiteVeinOverlayTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsMalachiteVeinOverlayPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = MalachiteVeinOverlayPreferencesSnapshot(
            bandStyle: .emerald,
            veinOpacity: 0.72,
            bandScale: 2.0,
            shimmerEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsMalachiteVeinOverlayPreferencesStore.defaultStorageKey)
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
        let store = InMemoryMalachiteVeinOverlayPreferencesStore()
        let controller = MalachiteVeinOverlayPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setBandStyle(.deepForest)
        controller.setVeinOpacity(0.85)
        controller.setBandScale(2.1)
        controller.setShimmerEnabled(true)
        XCTAssertEqual(controller.snapshot.bandStyle, .deepForest)
        XCTAssertEqual(controller.snapshot.veinOpacity, 0.85, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.bandScale, 2.1, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.shimmerEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setBandStyle(.emerald)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.bandStyle, .deepForest)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
