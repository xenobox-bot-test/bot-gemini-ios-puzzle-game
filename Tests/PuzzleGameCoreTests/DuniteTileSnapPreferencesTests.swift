import XCTest
@testable import PuzzleGameCore

final class DuniteTileSnapPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = DuniteTileSnapPreferencesSnapshot.default
        XCTAssertEqual(snapshot.snapCurve, .spring)
        XCTAssertEqual(snapshot.snapDurationSeconds, 0.18, accuracy: 0.0001)
        XCTAssertEqual(snapshot.magnetRadiusPoints, 14.0, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectReduceMotionEnabled)

        let clampedLow = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .linear,
            snapDurationSeconds: -0.0,
            magnetRadiusPoints: 0.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertEqual(clampedLow.snapDurationSeconds, 0.05, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.magnetRadiusPoints, 4.0, accuracy: 0.0001)

        let nonFinite = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .easeOut,
            snapDurationSeconds: .nan,
            magnetRadiusPoints: .infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.snapDurationSeconds, 0.18, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.magnetRadiusPoints, 14.0, accuracy: 0.0001)

        let negInfinity = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .spring,
            snapDurationSeconds: -.infinity,
            magnetRadiusPoints: -.infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.snapDurationSeconds, 0.18, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.magnetRadiusPoints, 14.0, accuracy: 0.0001)
    }

    func testEffectiveDurationAndMagnetRadiusGuards() {
        let spring = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .spring,
            snapDurationSeconds: 0.2,
            magnetRadiusPoints: 16.0,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(spring.effectiveSnapDurationSeconds(isReduceMotionActive: false), 0.23, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveSnapDurationSeconds(isReduceMotionActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveSnapDurationSeconds(isReduceMotionActive: true).sign, .plus)

        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: 64.0), 16.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: 128.0), 32.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: 24.0), 6.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: .infinity), 32.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: -.infinity), 6.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: .nan), 16.0, accuracy: 0.0001)
        XCTAssertEqual(spring.effectiveMagnetRadiusPoints(tileSizePoints: -0.0), 6.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .easeOut,
            snapDurationSeconds: 0.25,
            magnetRadiusPoints: 20.0,
            respectReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(DuniteTileSnapPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = Data(#"{"snapCurve":"spring","snapDurationSeconds":1.0,"magnetRadiusPoints":14.0,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(DuniteTileSnapPreferencesSnapshot.self, from: invalidDuration))

        let invalidRadius = Data(#"{"snapCurve":"spring","snapDurationSeconds":0.18,"magnetRadiusPoints":64.0,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(DuniteTileSnapPreferencesSnapshot.self, from: invalidRadius))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "DuniteTileSnapPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsDuniteTileSnapPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = DuniteTileSnapPreferencesSnapshot(
            snapCurve: .linear,
            snapDurationSeconds: 0.3,
            magnetRadiusPoints: 22.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsDuniteTileSnapPreferencesStore.defaultStorageKey)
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
        let store = InMemoryDuniteTileSnapPreferencesStore()
        let controller = DuniteTileSnapPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setSnapCurve(.easeOut)
        controller.setSnapDurationSeconds(0.24)
        controller.setMagnetRadiusPoints(18.0)
        controller.setRespectReduceMotionEnabled(false)

        XCTAssertEqual(controller.snapshot.snapCurve, .easeOut)
        XCTAssertEqual(controller.snapshot.snapDurationSeconds, 0.24, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.magnetRadiusPoints, 18.0, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setSnapDurationSeconds(0.1)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.snapDurationSeconds, 0.24, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
