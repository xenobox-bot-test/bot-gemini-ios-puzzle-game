import XCTest
@testable import PuzzleGameCore

final class QuartziteSparkTrailPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(QuartziteSparkTrailBounds.clampTrailOpacity(-0.2), 0.0)
        XCTAssertEqual(QuartziteSparkTrailBounds.clampTrailOpacity(1.9), 1.0)
        XCTAssertEqual(
            QuartziteSparkTrailBounds.clampTrailOpacity(.nan),
            QuartziteSparkTrailBounds.defaultTrailOpacity
        )
        XCTAssertEqual(
            QuartziteSparkTrailBounds.clampTrailOpacity(.infinity),
            QuartziteSparkTrailBounds.defaultTrailOpacity
        )
        XCTAssertFalse(QuartziteSparkTrailBounds.clampTrailOpacity(-0.0).sign == .minus)

        XCTAssertEqual(
            QuartziteSparkTrailBounds.clampFadeDurationSeconds(0.02),
            QuartziteSparkTrailBounds.minFadeDurationSeconds
        )
        XCTAssertEqual(
            QuartziteSparkTrailBounds.clampFadeDurationSeconds(4.0),
            QuartziteSparkTrailBounds.maxFadeDurationSeconds
        )
        XCTAssertEqual(
            QuartziteSparkTrailBounds.clampFadeDurationSeconds(.nan),
            QuartziteSparkTrailBounds.defaultFadeDurationSeconds
        )
    }

    func testEffectiveParticleCountAndOpacityGuards() {
        let snapshot = QuartziteSparkTrailPreferencesSnapshot(
            trailDensity: .balanced,
            trailOpacity: 0.5,
            fadeDurationSeconds: 0.8,
            reducedMotionRespectEnabled: true
        )
        XCTAssertEqual(snapshot.effectiveParticleCount(velocity: 1.0, isReduceMotionActive: true), 0)
        XCTAssertEqual(snapshot.effectiveParticleCount(velocity: 0.0, isReduceMotionActive: false), 6)
        XCTAssertEqual(snapshot.effectiveParticleCount(velocity: -1.0, isReduceMotionActive: false), 12)
        XCTAssertEqual(
            snapshot.effectiveParticleCount(velocity: 3.0, isReduceMotionActive: false),
            snapshot.effectiveParticleCount(velocity: 10.0, isReduceMotionActive: false)
        )
        XCTAssertEqual(snapshot.effectiveParticleCount(velocity: .nan, isReduceMotionActive: false), 6)
        XCTAssertEqual(
            snapshot.effectiveParticleCount(velocity: .infinity, isReduceMotionActive: false),
            snapshot.effectiveParticleCount(velocity: QuartziteSparkTrailBounds.maxVelocity, isReduceMotionActive: false)
        )
        XCTAssertEqual(
            snapshot.effectiveParticleCount(velocity: -.infinity, isReduceMotionActive: false),
            snapshot.effectiveParticleCount(velocity: QuartziteSparkTrailBounds.maxVelocity, isReduceMotionActive: false)
        )

        XCTAssertEqual(snapshot.effectiveTrailOpacity(streakLevel: 4, isReduceMotionActive: true), 0.0)
        XCTAssertGreaterThan(
            snapshot.effectiveTrailOpacity(streakLevel: 4, isReduceMotionActive: false),
            snapshot.effectiveTrailOpacity(streakLevel: 0, isReduceMotionActive: false)
        )
        XCTAssertEqual(
            snapshot.effectiveTrailOpacity(streakLevel: 10, isReduceMotionActive: false),
            snapshot.effectiveTrailOpacity(streakLevel: 99, isReduceMotionActive: false),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            snapshot.effectiveTrailOpacity(streakLevel: -5, isReduceMotionActive: false),
            snapshot.effectiveTrailOpacity(streakLevel: 0, isReduceMotionActive: false),
            accuracy: 0.0001
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = QuartziteSparkTrailPreferencesSnapshot(
            trailDensity: .luminous,
            trailOpacity: 0.72,
            fadeDurationSeconds: 1.15,
            reducedMotionRespectEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(QuartziteSparkTrailPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidOpacity = Data(
            #"{"trailDensity":"balanced","trailOpacity":1.5,"fadeDurationSeconds":0.65,"reducedMotionRespectEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(QuartziteSparkTrailPreferencesSnapshot.self, from: invalidOpacity)
        )

        let invalidFade = Data(
            #"{"trailDensity":"balanced","trailOpacity":0.5,"fadeDurationSeconds":0.05,"reducedMotionRespectEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(QuartziteSparkTrailPreferencesSnapshot.self, from: invalidFade)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "QuartziteSparkTrailTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsQuartziteSparkTrailPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = QuartziteSparkTrailPreferencesSnapshot(
            trailDensity: .sparse,
            trailOpacity: 0.38,
            fadeDurationSeconds: 1.4,
            reducedMotionRespectEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsQuartziteSparkTrailPreferencesStore.defaultStorageKey)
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
        let store = InMemoryQuartziteSparkTrailPreferencesStore()
        let controller = QuartziteSparkTrailPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setTrailDensity(.luminous)
        controller.setTrailOpacity(0.88)
        controller.setFadeDurationSeconds(1.6)
        controller.setReducedMotionRespectEnabled(false)
        XCTAssertEqual(controller.snapshot.trailDensity, .luminous)
        XCTAssertEqual(controller.snapshot.trailOpacity, 0.88, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.fadeDurationSeconds, 1.6, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.reducedMotionRespectEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setTrailDensity(.sparse)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.trailDensity, .luminous)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
