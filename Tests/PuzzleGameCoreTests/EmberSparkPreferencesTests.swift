import XCTest
@testable import PuzzleGameCore

final class EmberSparkPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = EmberSparkPreferencesSnapshot(
            isEnabled: true,
            palette: .gold,
            particleCount: 1,
            driftHeightPoints: 2,
            comboOnly: true
        )
        XCTAssertEqual(low.particleCount, EmberSparkBounds.minParticleCount)
        XCTAssertEqual(low.driftHeightPoints, EmberSparkBounds.minDriftHeightPoints)

        let high = EmberSparkPreferencesSnapshot(
            isEnabled: true,
            palette: .violet,
            particleCount: 999,
            driftHeightPoints: 500,
            comboOnly: false
        )
        XCTAssertEqual(high.particleCount, EmberSparkBounds.maxParticleCount)
        XCTAssertEqual(high.driftHeightPoints, EmberSparkBounds.maxDriftHeightPoints)
    }

    func testEffectiveCountAndSparkSampleGuards() throws {
        let snapshot = EmberSparkPreferencesSnapshot(
            isEnabled: true,
            palette: .copper,
            particleCount: 16,
            driftHeightPoints: 60,
            comboOnly: true
        )
        XCTAssertEqual(snapshot.effectiveParticleCount(comboCount: 1), 0)
        XCTAssertEqual(snapshot.effectiveParticleCount(comboCount: 2), 16)
        XCTAssertEqual(snapshot.effectiveParticleCount(comboCount: 5), 20)

        let mid = try XCTUnwrap(snapshot.sparkSample(normalizedProgress: 0.5))
        XCTAssertEqual(mid.verticalOffsetPoints, 30, accuracy: 1e-9)
        XCTAssertEqual(mid.opacity, 0.75, accuracy: 1e-9)
        XCTAssertNil(snapshot.sparkSample(normalizedProgress: -0.1))
        XCTAssertNil(snapshot.sparkSample(normalizedProgress: 1.2))
        XCTAssertNil(snapshot.sparkSample(normalizedProgress: .nan))
        XCTAssertNil(snapshot.sparkSample(normalizedProgress: .infinity))
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = EmberSparkPreferencesSnapshot(
            isEnabled: true,
            palette: .violet,
            particleCount: 20,
            driftHeightPoints: 72,
            comboOnly: false
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(EmberSparkPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalid = #"{"isEnabled":true,"palette":"gold","particleCount":2,"driftHeightPoints":48,"comboOnly":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(EmberSparkPreferencesSnapshot.self, from: invalid))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "EmberSparkPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsEmberSparkPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = EmberSparkPreferencesSnapshot(
            isEnabled: true,
            palette: .copper,
            particleCount: 18,
            driftHeightPoints: 40,
            comboOnly: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsEmberSparkPreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData error")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertNil(try store.load().get())
    }

    @MainActor
    func testControllerMutationsErrorsAndReset() {
        let store = InMemoryEmberSparkPreferencesStore()
        let controller = EmberSparkPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPalette(.violet))
        XCTAssertEqual(controller.snapshot.palette, .violet)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setPalette(.violet))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setParticleCount(24))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.particleCount, EmberSparkBounds.defaultParticleCount)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
