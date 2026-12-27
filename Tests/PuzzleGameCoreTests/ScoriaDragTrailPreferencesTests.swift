import XCTest
@testable import PuzzleGameCore

final class ScoriaDragTrailPreferencesTests: XCTestCase {
    func testDefaultValuesAndClamping() {
        let snapshot = ScoriaDragTrailPreferencesSnapshot.default
        XCTAssertEqual(snapshot.trailStyle, .ribbon)
        XCTAssertEqual(snapshot.trailLengthPoints, 100.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.fadeOpacity, 0.7, accuracy: 0.0001)
        XCTAssertTrue(snapshot.respectReduceMotionEnabled)

        let clampedLow = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .spark,
            trailLengthPoints: -0.0,
            fadeOpacity: 0.0,
            respectReduceMotionEnabled: false
        )
        XCTAssertEqual(clampedLow.trailLengthPoints, 20.0, accuracy: 0.0001)
        XCTAssertEqual(clampedLow.fadeOpacity, 0.1, accuracy: 0.0001)

        let nonFinite = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .ember,
            trailLengthPoints: .nan,
            fadeOpacity: .infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(nonFinite.trailLengthPoints, 100.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.fadeOpacity, 0.7, accuracy: 0.0001)

        let negInfinity = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .ribbon,
            trailLengthPoints: -.infinity,
            fadeOpacity: -.infinity,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(negInfinity.trailLengthPoints, 100.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.fadeOpacity, 0.7, accuracy: 0.0001)
    }

    func testEffectiveOpacityAndTrailLengthGuards() {
        let ember = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .ember,
            trailLengthPoints: 100.0,
            fadeOpacity: 0.8,
            respectReduceMotionEnabled: true
        )
        XCTAssertEqual(ember.effectiveFadeOpacity(isReduceMotionActive: false), 0.8, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveFadeOpacity(isReduceMotionActive: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveFadeOpacity(isReduceMotionActive: true).sign, .plus)

        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: 0.0), 60.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: 1000.0), 120.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: .infinity), 120.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: -.infinity), 60.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: .nan), 60.0, accuracy: 0.0001)
        XCTAssertEqual(ember.effectiveTrailLengthPoints(velocityPointsPerSecond: -0.0), 60.0, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .spark,
            trailLengthPoints: 150.0,
            fadeOpacity: 0.9,
            respectReduceMotionEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(ScoriaDragTrailPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidLength = Data(#"{"trailStyle":"ribbon","trailLengthPoints":300.0,"fadeOpacity":0.7,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ScoriaDragTrailPreferencesSnapshot.self, from: invalidLength))

        let invalidOpacity = Data(#"{"trailStyle":"ribbon","trailLengthPoints":100.0,"fadeOpacity":1.5,"respectReduceMotionEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ScoriaDragTrailPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "ScoriaDragTrailPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsScoriaDragTrailPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ScoriaDragTrailPreferencesSnapshot(
            trailStyle: .ember,
            trailLengthPoints: 180.0,
            fadeOpacity: 0.85,
            respectReduceMotionEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsScoriaDragTrailPreferencesStore.defaultStorageKey)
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
        let store = InMemoryScoriaDragTrailPreferencesStore()
        let controller = ScoriaDragTrailPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setTrailStyle(.ember)
        controller.setTrailLengthPoints(160.0)
        controller.setFadeOpacity(0.9)
        controller.setRespectReduceMotionEnabled(false)

        XCTAssertEqual(controller.snapshot.trailStyle, .ember)
        XCTAssertEqual(controller.snapshot.trailLengthPoints, 160.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.fadeOpacity, 0.9, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.respectReduceMotionEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setTrailLengthPoints(80.0)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.trailLengthPoints, 160.0, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
