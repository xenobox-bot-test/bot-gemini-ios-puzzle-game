import XCTest
@testable import PuzzleGameCore

final class ShaleTileShadowPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(ShaleTileShadowBounds.clampBlurRadiusPoints(-2.0), 0.0)
        XCTAssertEqual(
            ShaleTileShadowBounds.clampBlurRadiusPoints(40.0),
            ShaleTileShadowBounds.maxBlurRadiusPoints
        )
        XCTAssertEqual(
            ShaleTileShadowBounds.clampBlurRadiusPoints(.nan),
            ShaleTileShadowBounds.defaultBlurRadiusPoints
        )
        XCTAssertEqual(
            ShaleTileShadowBounds.clampBlurRadiusPoints(.infinity),
            ShaleTileShadowBounds.defaultBlurRadiusPoints
        )
        XCTAssertFalse(ShaleTileShadowBounds.clampBlurRadiusPoints(-0.0).sign == .minus)

        XCTAssertEqual(ShaleTileShadowBounds.clampShadowOpacity(-0.3), 0.0)
        XCTAssertEqual(ShaleTileShadowBounds.clampShadowOpacity(1.7), 1.0)
        XCTAssertEqual(
            ShaleTileShadowBounds.clampShadowOpacity(.nan),
            ShaleTileShadowBounds.defaultShadowOpacity
        )
        XCTAssertFalse(ShaleTileShadowBounds.clampShadowOpacity(-0.0).sign == .minus)
    }

    func testEffectiveBlurAndOpacityGuards() {
        let snapshot = ShaleTileShadowPreferencesSnapshot(
            shadowProfile: .elevated,
            blurRadiusPoints: 8.0,
            shadowOpacity: 0.4,
            flattenWhenDraggingEnabled: true
        )
        XCTAssertEqual(snapshot.effectiveBlurRadius(liftFactor: 1.0, isDragging: true), 0.0)
        XCTAssertEqual(snapshot.effectiveBlurRadius(liftFactor: 1.0, isDragging: false), 10.8, accuracy: 0.0001)
        XCTAssertEqual(
            snapshot.effectiveBlurRadius(liftFactor: .infinity, isDragging: false),
            snapshot.effectiveBlurRadius(liftFactor: ShaleTileShadowBounds.maxLiftFactor, isDragging: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveBlurRadius(liftFactor: -.infinity, isDragging: false),
            snapshot.effectiveBlurRadius(liftFactor: ShaleTileShadowBounds.minLiftFactor, isDragging: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveBlurRadius(liftFactor: .nan, isDragging: false),
            snapshot.effectiveBlurRadius(liftFactor: 1.0, isDragging: false),
            accuracy: 0.0001
        )

        XCTAssertEqual(snapshot.effectiveShadowOpacity(isDarkMode: false, isDragging: true), 0.0)
        XCTAssertGreaterThan(
            snapshot.effectiveShadowOpacity(isDarkMode: true, isDragging: false),
            snapshot.effectiveShadowOpacity(isDarkMode: false, isDragging: false)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = ShaleTileShadowPreferencesSnapshot(
            shadowProfile: .soft,
            blurRadiusPoints: 12.0,
            shadowOpacity: 0.55,
            flattenWhenDraggingEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(ShaleTileShadowPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidBlur = Data(
            #"{"shadowProfile":"grounded","blurRadiusPoints":30.0,"shadowOpacity":0.3,"flattenWhenDraggingEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ShaleTileShadowPreferencesSnapshot.self, from: invalidBlur)
        )

        let invalidOpacity = Data(
            #"{"shadowProfile":"grounded","blurRadiusPoints":8.0,"shadowOpacity":1.5,"flattenWhenDraggingEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(ShaleTileShadowPreferencesSnapshot.self, from: invalidOpacity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "ShaleTileShadowTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsShaleTileShadowPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ShaleTileShadowPreferencesSnapshot(
            shadowProfile: .elevated,
            blurRadiusPoints: 14.0,
            shadowOpacity: 0.65,
            flattenWhenDraggingEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsShaleTileShadowPreferencesStore.defaultStorageKey)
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
        let store = InMemoryShaleTileShadowPreferencesStore()
        let controller = ShaleTileShadowPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setShadowProfile(.elevated)
        controller.setBlurRadiusPoints(15.0)
        controller.setShadowOpacity(0.75)
        controller.setFlattenWhenDraggingEnabled(true)
        XCTAssertEqual(controller.snapshot.shadowProfile, .elevated)
        XCTAssertEqual(controller.snapshot.blurRadiusPoints, 15.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.shadowOpacity, 0.75, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.flattenWhenDraggingEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setShadowProfile(.soft)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.shadowProfile, .elevated)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
