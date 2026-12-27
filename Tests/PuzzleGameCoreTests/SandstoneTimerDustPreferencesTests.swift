import XCTest
@testable import PuzzleGameCore

final class SandstoneTimerDustPreferencesTests: XCTestCase {
    func testBoundsClampAndNormalizeNegativeZero() {
        XCTAssertEqual(SandstoneTimerDustBounds.clampFlowDensity(-0.2), 0.0)
        XCTAssertEqual(SandstoneTimerDustBounds.clampFlowDensity(1.5), 1.0)
        XCTAssertEqual(
            SandstoneTimerDustBounds.clampFlowDensity(.nan),
            SandstoneTimerDustBounds.defaultFlowDensity
        )
        XCTAssertEqual(
            SandstoneTimerDustBounds.clampFlowDensity(.infinity),
            SandstoneTimerDustBounds.defaultFlowDensity
        )
        XCTAssertFalse(SandstoneTimerDustBounds.clampFlowDensity(-0.0).sign == .minus)

        XCTAssertEqual(
            SandstoneTimerDustBounds.clampTrailFadeSeconds(0.01),
            SandstoneTimerDustBounds.minTrailFadeSeconds
        )
        XCTAssertEqual(
            SandstoneTimerDustBounds.clampTrailFadeSeconds(5.0),
            SandstoneTimerDustBounds.maxTrailFadeSeconds
        )
        XCTAssertEqual(
            SandstoneTimerDustBounds.clampTrailFadeSeconds(.nan),
            SandstoneTimerDustBounds.defaultTrailFadeSeconds
        )
    }

    func testParticleCountAndTrailOpacityGuards() {
        let withBurst = SandstoneTimerDustPreferencesSnapshot(
            grainTint: .canyon,
            flowDensity: 0.8,
            trailFadeSeconds: 1.0,
            flipBurstEnabled: true
        )
        XCTAssertEqual(withBurst.particleCount(remainingRatio: 0.5, maxParticles: 0), 0)
        XCTAssertEqual(withBurst.particleCount(remainingRatio: .nan, maxParticles: 100), 0)
        XCTAssertEqual(withBurst.particleCount(remainingRatio: .infinity, maxParticles: 100), 0)
        XCTAssertEqual(withBurst.particleCount(remainingRatio: -0.2, maxParticles: 100), 0)
        XCTAssertLessThanOrEqual(withBurst.particleCount(remainingRatio: 1.0, maxParticles: 100), 100)

        var withoutBurst = withBurst
        withoutBurst.flipBurstEnabled = false
        XCTAssertGreaterThan(
            withBurst.particleCount(remainingRatio: 0.95, maxParticles: 100),
            withoutBurst.particleCount(remainingRatio: 0.95, maxParticles: 100)
        )

        XCTAssertEqual(withBurst.trailOpacity(ageSeconds: -0.1), 0.0)
        XCTAssertEqual(withBurst.trailOpacity(ageSeconds: .nan), 0.0)
        XCTAssertEqual(withBurst.trailOpacity(ageSeconds: 1.0), 0.0)
        XCTAssertGreaterThan(
            withBurst.trailOpacity(ageSeconds: 0.2),
            withBurst.trailOpacity(ageSeconds: 0.8)
        )
    }

    func testCodableRoundTripAndStrictValidation() throws {
        let snapshot = SandstoneTimerDustPreferencesSnapshot(
            grainTint: .dusk,
            flowDensity: 0.42,
            trailFadeSeconds: 1.25,
            flipBurstEnabled: false
        )
        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(SandstoneTimerDustPreferencesSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)

        let invalidDensity = Data(
            #"{"grainTint":"dune","flowDensity":1.5,"trailFadeSeconds":0.5,"flipBurstEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(SandstoneTimerDustPreferencesSnapshot.self, from: invalidDensity)
        )

        let invalidFade = Data(
            #"{"grainTint":"dune","flowDensity":0.5,"trailFadeSeconds":0.05,"flipBurstEnabled":true}"#.utf8
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(SandstoneTimerDustPreferencesSnapshot.self, from: invalidFade)
        )
    }

    func testUserDefaultsStorePersistenceCorruptionAndClear() {
        let suiteName = "SandstoneTimerDustTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsSandstoneTimerDustPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = SandstoneTimerDustPreferencesSnapshot(
            grainTint: .canyon,
            flowDensity: 0.72,
            trailFadeSeconds: 1.1,
            flipBurstEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsSandstoneTimerDustPreferencesStore.defaultStorageKey)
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
        let store = InMemorySandstoneTimerDustPreferencesStore()
        let controller = SandstoneTimerDustPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setGrainTint(.dusk)
        controller.setFlowDensity(0.9)
        controller.setTrailFadeSeconds(1.6)
        controller.setFlipBurstEnabled(false)
        XCTAssertEqual(controller.snapshot.grainTint, .dusk)
        XCTAssertEqual(controller.snapshot.flowDensity, 0.9, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.trailFadeSeconds, 1.6, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.flipBurstEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setGrainTint(.canyon)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.grainTint, .dusk)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
