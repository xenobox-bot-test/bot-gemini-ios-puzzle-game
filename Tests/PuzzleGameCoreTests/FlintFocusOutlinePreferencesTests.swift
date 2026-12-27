import XCTest
@testable import PuzzleGameCore

final class FlintFocusOutlinePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampStrokeWidthPoints(0.2),
            FlintFocusOutlineBounds.minStrokeWidthPoints
        )
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampStrokeWidthPoints(12.0),
            FlintFocusOutlineBounds.maxStrokeWidthPoints
        )
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampStrokeWidthPoints(.nan),
            FlintFocusOutlineBounds.defaultStrokeWidthPoints
        )
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampStrokeWidthPoints(.infinity),
            FlintFocusOutlineBounds.defaultStrokeWidthPoints
        )

        XCTAssertEqual(
            FlintFocusOutlineBounds.clampContrastOpacity(0.05),
            FlintFocusOutlineBounds.minContrastOpacity
        )
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampContrastOpacity(1.6),
            FlintFocusOutlineBounds.maxContrastOpacity
        )
        XCTAssertEqual(
            FlintFocusOutlineBounds.clampContrastOpacity(.nan),
            FlintFocusOutlineBounds.defaultContrastOpacity
        )
        XCTAssertFalse(FlintFocusOutlineBounds.clampContrastOpacity(-0.0).sign == .minus)
    }

    func testEffectiveStrokeWidthAndOpacityGuards() {
        let snapshot = FlintFocusOutlinePreferencesSnapshot(
            outlineStyle: .doubleRing,
            strokeWidthPoints: 2.0,
            contrastOpacity: 0.7,
            highContrastBoostEnabled: true
        )
        XCTAssertEqual(
            snapshot.effectiveStrokeWidthPoints(zoomFactor: 1.0, isIncreaseContrastActive: false),
            2.8,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveStrokeWidthPoints(zoomFactor: 1.0, isIncreaseContrastActive: true),
            3.5,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveStrokeWidthPoints(zoomFactor: .infinity, isIncreaseContrastActive: false),
            snapshot.effectiveStrokeWidthPoints(zoomFactor: FlintFocusOutlineBounds.maxZoomFactor, isIncreaseContrastActive: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveStrokeWidthPoints(zoomFactor: -.infinity, isIncreaseContrastActive: false),
            snapshot.effectiveStrokeWidthPoints(zoomFactor: FlintFocusOutlineBounds.minZoomFactor, isIncreaseContrastActive: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveStrokeWidthPoints(zoomFactor: .nan, isIncreaseContrastActive: false),
            2.8,
            accuracy: 0.0001
        )

        XCTAssertEqual(snapshot.effectiveContrastOpacity(isIncreaseContrastActive: true), 0.95, accuracy: 0.0001)
        XCTAssertEqual(snapshot.effectiveContrastOpacity(isIncreaseContrastActive: false), 0.7, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = FlintFocusOutlinePreferencesSnapshot(
            outlineStyle: .dashed,
            strokeWidthPoints: 4.5,
            contrastOpacity: 0.85,
            highContrastBoostEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FlintFocusOutlinePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidWidth = Data(
            #"{"outlineStyle":"crisp","strokeWidthPoints":10.0,"contrastOpacity":0.9,"highContrastBoostEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(FlintFocusOutlinePreferencesSnapshot.self, from: invalidWidth)
        )

        let invalidOpacity = Data(
            #"{"outlineStyle":"crisp","strokeWidthPoints":2.5,"contrastOpacity":0.1,"highContrastBoostEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(FlintFocusOutlinePreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "FlintFocusOutlineTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsFlintFocusOutlinePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = FlintFocusOutlinePreferencesSnapshot(
            outlineStyle: .doubleRing,
            strokeWidthPoints: 5.0,
            contrastOpacity: 0.75,
            highContrastBoostEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsFlintFocusOutlinePreferencesStore.defaultStorageKey)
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
        let store = InMemoryFlintFocusOutlinePreferencesStore()
        let controller = FlintFocusOutlinePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setOutlineStyle(.dashed)
        controller.setStrokeWidthPoints(6.0)
        controller.setContrastOpacity(0.8)
        controller.setHighContrastBoostEnabled(false)
        XCTAssertEqual(controller.snapshot.outlineStyle, .dashed)
        XCTAssertEqual(controller.snapshot.strokeWidthPoints, 6.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.contrastOpacity, 0.8, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.highContrastBoostEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setOutlineStyle(.doubleRing)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.outlineStyle, .dashed)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
