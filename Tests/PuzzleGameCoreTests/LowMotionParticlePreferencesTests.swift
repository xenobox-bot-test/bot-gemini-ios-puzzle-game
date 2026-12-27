import XCTest
@testable import PuzzleGameCore

final class LowMotionParticlePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryLowMotionParticlePreferencesStore()
        let controller = LowMotionParticlePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.densityPreset, .standard)
        XCTAssertEqual(controller.snapshot.maxActiveParticles, 60)
        XCTAssertEqual(controller.snapshot.burstDurationScale, 1.0, accuracy: 0.001)
        XCTAssertTrue(controller.snapshot.suppressFlashes)
        XCTAssertTrue(controller.snapshot.followSystemReduceMotion)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setDensityPreset(.standard))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setDensityPreset(.subtle))
        XCTAssertEqual(controller.snapshot.maxActiveParticles, 20)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMaxActiveParticles(500))
        XCTAssertEqual(controller.snapshot.maxActiveParticles, LowMotionParticleBounds.maxMaxParticles)
        XCTAssertTrue(controller.setBurstDurationScale(.infinity))
        XCTAssertEqual(controller.snapshot.burstDurationScale, 1.0, accuracy: 0.001)
    }

    func testEffectiveParticleCountAndBurstDuration() {
        let standard = LowMotionParticlePreferencesSnapshot.default
        XCTAssertEqual(standard.effectiveParticleCount(requestedCount: 80, systemReduceMotion: false), 60)
        XCTAssertEqual(standard.effectiveParticleCount(requestedCount: 25, systemReduceMotion: false), 25)
        XCTAssertEqual(standard.effectiveParticleCount(requestedCount: 80, systemReduceMotion: true), 0)
        XCTAssertEqual(standard.effectiveBurstDuration(baseSeconds: 2.0, systemReduceMotion: false), 2.0, accuracy: 0.001)
        XCTAssertEqual(standard.effectiveBurstDuration(baseSeconds: 2.0, systemReduceMotion: true), 0.0, accuracy: 0.001)
        XCTAssertEqual(standard.effectiveBurstDuration(baseSeconds: .nan, systemReduceMotion: false), 0.0, accuracy: 0.001)

        let overrideReduceMotion = LowMotionParticlePreferencesSnapshot(
            densityPreset: .vivid,
            maxActiveParticles: 90,
            burstDurationScale: 0.5,
            suppressFlashes: false,
            followSystemReduceMotion: false
        )
        XCTAssertEqual(overrideReduceMotion.effectiveParticleCount(requestedCount: 100, systemReduceMotion: true), 90)
        XCTAssertEqual(overrideReduceMotion.effectiveBurstDuration(baseSeconds: 2.0, systemReduceMotion: true), 1.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedCountDecoding() throws {
        let suiteName = "LowMotionParticlePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "lowMotionParticle.test"
        let store = UserDefaultsLowMotionParticlePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = LowMotionParticlePreferencesSnapshot(
            densityPreset: .subtle,
            maxActiveParticles: 15,
            burstDurationScale: 0.6,
            suppressFlashes: true,
            followSystemReduceMotion: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"densityPreset":"standard","maxActiveParticles":200,"burstDurationScale":1.0,"suppressFlashes":true,"followSystemReduceMotion":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case LowMotionParticlePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryLowMotionParticlePreferencesStore()
        store.forcedLoadError = .corruptedData("invalid")
        let controller = LowMotionParticlePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("invalid"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setSuppressFlashes(false))
        XCTAssertTrue(controller.snapshot.suppressFlashes)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
