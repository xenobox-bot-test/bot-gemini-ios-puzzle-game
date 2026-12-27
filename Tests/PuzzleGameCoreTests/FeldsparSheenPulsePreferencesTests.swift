import XCTest
@testable import PuzzleGameCore

final class FeldsparSheenPulsePreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(FeldsparSheenPulseBounds.clampSheenStrength(-0.2), 0.0)
        XCTAssertEqual(FeldsparSheenPulseBounds.clampSheenStrength(1.8), 1.0)
        XCTAssertEqual(
            FeldsparSheenPulseBounds.clampSheenStrength(.nan),
            FeldsparSheenPulseBounds.defaultSheenStrength
        )
        XCTAssertEqual(
            FeldsparSheenPulseBounds.clampSheenStrength(.infinity),
            FeldsparSheenPulseBounds.defaultSheenStrength
        )
        XCTAssertFalse(FeldsparSheenPulseBounds.clampSheenStrength(-0.0).sign == .minus)

        XCTAssertEqual(FeldsparSheenPulseBounds.clampSpecularAngleDegrees(-10.0), 0.0)
        XCTAssertEqual(FeldsparSheenPulseBounds.clampSpecularAngleDegrees(120.0), 90.0)
        XCTAssertEqual(
            FeldsparSheenPulseBounds.clampSpecularAngleDegrees(.nan),
            FeldsparSheenPulseBounds.defaultSpecularAngleDegrees
        )
        XCTAssertFalse(FeldsparSheenPulseBounds.clampSpecularAngleDegrees(-0.0).sign == .minus)
    }

    func testPulseFactorAndAngleGuards() {
        let snapshot = FeldsparSheenPulsePreferencesSnapshot(
            pulseCadence: .rhythmic,
            sheenStrength: 0.6,
            specularAngleDegrees: 45.0,
            pauseWhenIdleEnabled: true
        )
        XCTAssertEqual(snapshot.pulseFactor(elapsedSeconds: 0.6, isIdle: true), 0.0)
        XCTAssertEqual(snapshot.pulseFactor(elapsedSeconds: .nan, isIdle: false), 0.0)
        XCTAssertEqual(snapshot.pulseFactor(elapsedSeconds: 0.6, isIdle: false), 0.6, accuracy: 0.0001)
        XCTAssertEqual(snapshot.pulseFactor(elapsedSeconds: 1.8, isIdle: false), 0.0, accuracy: 0.0001)
        XCTAssertFalse(snapshot.pulseFactor(elapsedSeconds: 1.8, isIdle: false).sign == .minus)

        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: 0.0), .pi / 4.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: 100.0), .pi / 2.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: -100.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: .nan), .pi / 4.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: .infinity), .pi / 2.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: -.infinity), 0.0, accuracy: 0.0001)
        XCTAssertFalse(snapshot.normalizedAngleRadians(tiltOffsetDegrees: -.infinity).sign == .minus)
        XCTAssertEqual(snapshot.normalizedAngleRadians(tiltOffsetDegrees: -0.0), .pi / 4.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = FeldsparSheenPulsePreferencesSnapshot(
            pulseCadence: .brisk,
            sheenStrength: 0.8,
            specularAngleDegrees: 60.0,
            pauseWhenIdleEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FeldsparSheenPulsePreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidStrength = Data(
            #"{"pulseCadence":"gentle","sheenStrength":1.2,"specularAngleDegrees":30.0,"pauseWhenIdleEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(FeldsparSheenPulsePreferencesSnapshot.self, from: invalidStrength)
        )

        let invalidAngle = Data(
            #"{"pulseCadence":"gentle","sheenStrength":0.5,"specularAngleDegrees":95.0,"pauseWhenIdleEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(FeldsparSheenPulsePreferencesSnapshot.self, from: invalidAngle)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "FeldsparSheenPulseTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsFeldsparSheenPulsePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = FeldsparSheenPulsePreferencesSnapshot(
            pulseCadence: .gentle,
            sheenStrength: 0.35,
            specularAngleDegrees: 22.0,
            pauseWhenIdleEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsFeldsparSheenPulsePreferencesStore.defaultStorageKey)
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
        let store = InMemoryFeldsparSheenPulsePreferencesStore()
        let controller = FeldsparSheenPulsePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setPulseCadence(.brisk)
        controller.setSheenStrength(0.75)
        controller.setSpecularAngleDegrees(50.0)
        controller.setPauseWhenIdleEnabled(false)
        XCTAssertEqual(controller.snapshot.pulseCadence, .brisk)
        XCTAssertEqual(controller.snapshot.sheenStrength, 0.75, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.specularAngleDegrees, 50.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.pauseWhenIdleEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setPulseCadence(.gentle)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.pulseCadence, .brisk)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
