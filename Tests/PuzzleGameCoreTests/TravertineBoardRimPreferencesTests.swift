import XCTest
@testable import PuzzleGameCore

final class TravertineBoardRimPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            TravertineBoardRimBounds.clampRimThicknessPoints(0.2),
            TravertineBoardRimBounds.minRimThicknessPoints
        )
        XCTAssertEqual(
            TravertineBoardRimBounds.clampRimThicknessPoints(20.0),
            TravertineBoardRimBounds.maxRimThicknessPoints
        )
        XCTAssertEqual(
            TravertineBoardRimBounds.clampRimThicknessPoints(.nan),
            TravertineBoardRimBounds.defaultRimThicknessPoints
        )
        XCTAssertEqual(
            TravertineBoardRimBounds.clampRimThicknessPoints(.infinity),
            TravertineBoardRimBounds.defaultRimThicknessPoints
        )

        XCTAssertEqual(TravertineBoardRimBounds.clampWarmthOpacity(-0.4), 0.0)
        XCTAssertEqual(TravertineBoardRimBounds.clampWarmthOpacity(1.7), 1.0)
        XCTAssertEqual(
            TravertineBoardRimBounds.clampWarmthOpacity(.nan),
            TravertineBoardRimBounds.defaultWarmthOpacity
        )
        XCTAssertFalse(TravertineBoardRimBounds.clampWarmthOpacity(-0.0).sign == .minus)
    }

    func testEffectiveRimThicknessAndOpacityGuards() {
        let snapshot = TravertineBoardRimPreferencesSnapshot(
            rimProfile: .stepped,
            rimThicknessPoints: 4.0,
            warmthOpacity: 0.6,
            adaptiveContrastEnabled: true
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: 1.0, isCompactLayout: false),
            5.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: 1.0, isCompactLayout: true),
            3.75,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: .nan, isCompactLayout: false),
            5.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: 10.0, isCompactLayout: false),
            snapshot.effectiveRimThickness(scaleFactor: 3.0, isCompactLayout: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: .infinity, isCompactLayout: false),
            snapshot.effectiveRimThickness(scaleFactor: 3.0, isCompactLayout: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimThickness(scaleFactor: -.infinity, isCompactLayout: false),
            snapshot.effectiveRimThickness(scaleFactor: 0.5, isCompactLayout: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimOpacity(ambientBrightness: .infinity),
            snapshot.effectiveRimOpacity(ambientBrightness: 1.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimOpacity(ambientBrightness: -.infinity),
            snapshot.effectiveRimOpacity(ambientBrightness: 0.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRimOpacity(ambientBrightness: .nan),
            snapshot.effectiveRimOpacity(ambientBrightness: 0.5),
            accuracy: 0.0001
        )

        XCTAssertGreaterThan(
            snapshot.effectiveRimOpacity(ambientBrightness: 0.1),
            snapshot.effectiveRimOpacity(ambientBrightness: 0.9)
        )
        let fixed = TravertineBoardRimPreferencesSnapshot(
            rimProfile: .rounded,
            rimThicknessPoints: 3.0,
            warmthOpacity: 0.5,
            adaptiveContrastEnabled: false
        )
        XCTAssertEqual(fixed.effectiveRimOpacity(ambientBrightness: 0.1), 0.5, accuracy: 0.0001)
        XCTAssertEqual(fixed.effectiveRimOpacity(ambientBrightness: 0.9), 0.5, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = TravertineBoardRimPreferencesSnapshot(
            rimProfile: .rounded,
            rimThicknessPoints: 6.5,
            warmthOpacity: 0.8,
            adaptiveContrastEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(TravertineBoardRimPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidThickness = Data(
            #"{"rimProfile":"chamfered","rimThicknessPoints":15.0,"warmthOpacity":0.5,"adaptiveContrastEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TravertineBoardRimPreferencesSnapshot.self, from: invalidThickness)
        )

        let invalidOpacity = Data(
            #"{"rimProfile":"chamfered","rimThicknessPoints":4.0,"warmthOpacity":-0.2,"adaptiveContrastEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(TravertineBoardRimPreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "TravertineBoardRimTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsTravertineBoardRimPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = TravertineBoardRimPreferencesSnapshot(
            rimProfile: .stepped,
            rimThicknessPoints: 8.0,
            warmthOpacity: 0.45,
            adaptiveContrastEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsTravertineBoardRimPreferencesStore.defaultStorageKey)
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
        let store = InMemoryTravertineBoardRimPreferencesStore()
        let controller = TravertineBoardRimPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setRimProfile(.stepped)
        controller.setRimThicknessPoints(7.5)
        controller.setWarmthOpacity(0.9)
        controller.setAdaptiveContrastEnabled(false)
        XCTAssertEqual(controller.snapshot.rimProfile, .stepped)
        XCTAssertEqual(controller.snapshot.rimThicknessPoints, 7.5, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.warmthOpacity, 0.9, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.adaptiveContrastEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setRimProfile(.rounded)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.rimProfile, .stepped)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
