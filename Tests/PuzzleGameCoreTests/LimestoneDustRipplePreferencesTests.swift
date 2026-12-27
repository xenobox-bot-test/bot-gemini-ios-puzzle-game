import XCTest
@testable import PuzzleGameCore

final class LimestoneDustRipplePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(
            LimestoneDustRippleBounds.clampRippleRadiusPoints(2.0),
            LimestoneDustRippleBounds.minRippleRadiusPoints
        )
        XCTAssertEqual(
            LimestoneDustRippleBounds.clampRippleRadiusPoints(100.0),
            LimestoneDustRippleBounds.maxRippleRadiusPoints
        )
        XCTAssertEqual(
            LimestoneDustRippleBounds.clampRippleRadiusPoints(.nan),
            LimestoneDustRippleBounds.defaultRippleRadiusPoints
        )
        XCTAssertEqual(
            LimestoneDustRippleBounds.clampRippleRadiusPoints(.infinity),
            LimestoneDustRippleBounds.defaultRippleRadiusPoints
        )

        XCTAssertEqual(LimestoneDustRippleBounds.clampRippleIntensity(-0.5), 0.0)
        XCTAssertEqual(LimestoneDustRippleBounds.clampRippleIntensity(1.6), 1.0)
        XCTAssertEqual(
            LimestoneDustRippleBounds.clampRippleIntensity(.nan),
            LimestoneDustRippleBounds.defaultRippleIntensity
        )
        XCTAssertFalse(LimestoneDustRippleBounds.clampRippleIntensity(-0.0).sign == .minus)
    }

    func testEffectiveRadiusAndOpacityGuards() {
        let snapshot = LimestoneDustRipplePreferencesSnapshot(
            rippleStyle: .concentric,
            rippleRadiusPoints: 40.0,
            rippleIntensity: 0.6,
            hapticSyncEnabled: true
        )
        XCTAssertEqual(snapshot.effectiveRadiusPoints(dropImpact: 1.0, elapsedSeconds: 0.0), 0.0)
        XCTAssertEqual(snapshot.effectiveRadiusPoints(dropImpact: 1.0, elapsedSeconds: -0.5), 0.0)
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: 2.0, elapsedSeconds: 1.0),
            40.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: 10.0, elapsedSeconds: 5.0),
            40.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: .nan, elapsedSeconds: 1.0),
            20.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: .infinity, elapsedSeconds: 1.0),
            40.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: -.infinity, elapsedSeconds: 1.0),
            20.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: 2.0, elapsedSeconds: .infinity),
            40.0,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveRadiusPoints(dropImpact: 2.0, elapsedSeconds: -.infinity),
            0.0,
            accuracy: 0.0001
        )
        XCTAssertFalse(
            snapshot.effectiveRadiusPoints(dropImpact: -0.0, elapsedSeconds: -0.0).sign == .minus
        )

        XCTAssertEqual(snapshot.effectiveRippleOpacity(elapsedSeconds: 0.5, totalDurationSeconds: 0.0), 0.0)
        XCTAssertEqual(snapshot.effectiveRippleOpacity(elapsedSeconds: 1.0, totalDurationSeconds: 1.0), 0.0)
        XCTAssertGreaterThan(
            snapshot.effectiveRippleOpacity(elapsedSeconds: 0.1, totalDurationSeconds: 1.0),
            snapshot.effectiveRippleOpacity(elapsedSeconds: 0.8, totalDurationSeconds: 1.0)
        )
        XCTAssertFalse(snapshot.effectiveRippleOpacity(elapsedSeconds: 1.0, totalDurationSeconds: 1.0).sign == .minus)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = LimestoneDustRipplePreferencesSnapshot(
            rippleStyle: .feathered,
            rippleRadiusPoints: 48.0,
            rippleIntensity: 0.75,
            hapticSyncEnabled: true
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(LimestoneDustRipplePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidRadius = Data(
            #"{"rippleStyle":"concentric","rippleRadiusPoints":90.0,"rippleIntensity":0.5,"hapticSyncEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(LimestoneDustRipplePreferencesSnapshot.self, from: invalidRadius)
        )

        let invalidIntensity = Data(
            #"{"rippleStyle":"concentric","rippleRadiusPoints":32.0,"rippleIntensity":-0.1,"hapticSyncEnabled":false}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(LimestoneDustRipplePreferencesSnapshot.self, from: invalidIntensity)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "LimestoneDustRippleTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsLimestoneDustRipplePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = LimestoneDustRipplePreferencesSnapshot(
            rippleStyle: .crisp,
            rippleRadiusPoints: 24.0,
            rippleIntensity: 0.35,
            hapticSyncEnabled: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsLimestoneDustRipplePreferencesStore.defaultStorageKey)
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
        let store = InMemoryLimestoneDustRipplePreferencesStore()
        let controller = LimestoneDustRipplePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setRippleStyle(.crisp)
        controller.setRippleRadiusPoints(56.0)
        controller.setRippleIntensity(0.82)
        controller.setHapticSyncEnabled(true)
        XCTAssertEqual(controller.snapshot.rippleStyle, .crisp)
        XCTAssertEqual(controller.snapshot.rippleRadiusPoints, 56.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.rippleIntensity, 0.82, accuracy: 0.0001)
        XCTAssertTrue(controller.snapshot.hapticSyncEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setRippleStyle(.feathered)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.rippleStyle, .crisp)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
