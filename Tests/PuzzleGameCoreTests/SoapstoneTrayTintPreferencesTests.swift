import XCTest
@testable import PuzzleGameCore

final class SoapstoneTrayTintPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(SoapstoneTrayTintBounds.clampTintOpacity(-0.3), 0.0)
        XCTAssertEqual(SoapstoneTrayTintBounds.clampTintOpacity(1.4), 1.0)
        XCTAssertEqual(
            SoapstoneTrayTintBounds.clampTintOpacity(.nan),
            SoapstoneTrayTintBounds.defaultTintOpacity
        )
        XCTAssertEqual(
            SoapstoneTrayTintBounds.clampTintOpacity(.infinity),
            SoapstoneTrayTintBounds.defaultTintOpacity
        )
        XCTAssertFalse(SoapstoneTrayTintBounds.clampTintOpacity(-0.0).sign == .minus)

        XCTAssertEqual(SoapstoneTrayTintBounds.clampMatteGrainLevel(-0.1), 0.0)
        XCTAssertEqual(SoapstoneTrayTintBounds.clampMatteGrainLevel(2.0), 1.0)
        XCTAssertEqual(
            SoapstoneTrayTintBounds.clampMatteGrainLevel(.nan),
            SoapstoneTrayTintBounds.defaultMatteGrainLevel
        )
        XCTAssertFalse(SoapstoneTrayTintBounds.clampMatteGrainLevel(-0.0).sign == .minus)
    }

    func testEffectiveOpacityAndGrainGuards() {
        let snapshot = SoapstoneTrayTintPreferencesSnapshot(
            tintTone: .sand,
            tintOpacity: 0.6,
            matteGrainLevel: 0.5,
            matchSystemAppearanceEnabled: true
        )
        XCTAssertGreaterThan(
            snapshot.effectiveTintOpacity(isDarkMode: false),
            snapshot.effectiveTintOpacity(isDarkMode: true)
        )
        let fixed = SoapstoneTrayTintPreferencesSnapshot(
            tintTone: .slate,
            tintOpacity: 0.4,
            matteGrainLevel: 0.5,
            matchSystemAppearanceEnabled: false
        )
        XCTAssertEqual(
            fixed.effectiveTintOpacity(isDarkMode: false),
            fixed.effectiveTintOpacity(isDarkMode: true),
            accuracy: 0.0001
        )

        XCTAssertEqual(
            snapshot.effectiveGrainLevel(zoomScale: 2.5),
            snapshot.effectiveGrainLevel(zoomScale: 10.0),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveGrainLevel(zoomScale: .infinity),
            snapshot.effectiveGrainLevel(zoomScale: 2.5),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveGrainLevel(zoomScale: -.infinity),
            snapshot.effectiveGrainLevel(zoomScale: 0.5),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveGrainLevel(zoomScale: .nan),
            snapshot.effectiveGrainLevel(zoomScale: 1.0),
            accuracy: 0.0001
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = SoapstoneTrayTintPreferencesSnapshot(
            tintTone: .slate,
            tintOpacity: 0.72,
            matteGrainLevel: 0.4,
            matchSystemAppearanceEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(SoapstoneTrayTintPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidOpacity = Data(
            #"{"tintTone":"sage","tintOpacity":1.5,"matteGrainLevel":0.3,"matchSystemAppearanceEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(SoapstoneTrayTintPreferencesSnapshot.self, from: invalidOpacity)
        )

        let invalidGrain = Data(
            #"{"tintTone":"sage","tintOpacity":0.5,"matteGrainLevel":-0.2,"matchSystemAppearanceEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(SoapstoneTrayTintPreferencesSnapshot.self, from: invalidGrain)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "SoapstoneTrayTintTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsSoapstoneTrayTintPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = SoapstoneTrayTintPreferencesSnapshot(
            tintTone: .sand,
            tintOpacity: 0.58,
            matteGrainLevel: 0.62,
            matchSystemAppearanceEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSoapstoneTrayTintPreferencesStore.defaultStorageKey)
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
        let store = InMemorySoapstoneTrayTintPreferencesStore()
        let controller = SoapstoneTrayTintPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setTintTone(.sand)
        controller.setTintOpacity(0.8)
        controller.setMatteGrainLevel(0.6)
        controller.setMatchSystemAppearanceEnabled(false)
        XCTAssertEqual(controller.snapshot.tintTone, .sand)
        XCTAssertEqual(controller.snapshot.tintOpacity, 0.8, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.matteGrainLevel, 0.6, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.matchSystemAppearanceEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setTintTone(.slate)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.tintTone, .sand)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
