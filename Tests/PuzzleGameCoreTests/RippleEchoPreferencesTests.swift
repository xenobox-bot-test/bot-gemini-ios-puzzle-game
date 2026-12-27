import XCTest
@testable import PuzzleGameCore

final class RippleEchoPreferencesTests: XCTestCase {
    func testSnapshotClampsOutOfRangeValues() {
        let low = RippleEchoPreferencesSnapshot(
            isEnabled: true,
            intensity: .whisper,
            durationMs: 10,
            maxRadiusPoints: 2,
            onlyOnMerge: true
        )
        XCTAssertEqual(low.durationMs, RippleEchoBounds.minDurationMs)
        XCTAssertEqual(low.maxRadiusPoints, RippleEchoBounds.minMaxRadiusPoints)

        let high = RippleEchoPreferencesSnapshot(
            isEnabled: true,
            intensity: .bold,
            durationMs: 5000,
            maxRadiusPoints: 999,
            onlyOnMerge: false
        )
        XCTAssertEqual(high.durationMs, RippleEchoBounds.maxDurationMs)
        XCTAssertEqual(high.maxRadiusPoints, RippleEchoBounds.maxMaxRadiusPoints)
    }

    func testRingStateProgressionMergeFilterAndNonFiniteInputs() throws {
        let snapshot = RippleEchoPreferencesSnapshot(
            isEnabled: true,
            intensity: .normal,
            durationMs: 400,
            maxRadiusPoints: 80,
            onlyOnMerge: true
        )
        XCTAssertNil(snapshot.ringState(elapsedMs: 100, isMerge: false))
        XCTAssertNil(snapshot.ringState(elapsedMs: -1, isMerge: true))
        XCTAssertNil(snapshot.ringState(elapsedMs: 401, isMerge: true))
        XCTAssertNil(snapshot.ringState(elapsedMs: .nan, isMerge: true))
        XCTAssertNil(snapshot.ringState(elapsedMs: .infinity, isMerge: true))

        let start = try XCTUnwrap(snapshot.ringState(elapsedMs: 0, isMerge: true))
        XCTAssertEqual(start.radiusPoints, 0)
        XCTAssertEqual(start.opacity, 0.5, accuracy: 1e-9)

        let mid = try XCTUnwrap(snapshot.ringState(elapsedMs: 200, isMerge: true))
        XCTAssertEqual(mid.radiusPoints, 60, accuracy: 1e-9)
        XCTAssertEqual(mid.opacity, 0.25, accuracy: 1e-9)

        let end = try XCTUnwrap(snapshot.ringState(elapsedMs: 400, isMerge: true))
        XCTAssertEqual(end.radiusPoints, 80, accuracy: 1e-9)
        XCTAssertEqual(end.opacity, 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = RippleEchoPreferencesSnapshot(
            isEnabled: true,
            intensity: .bold,
            durationMs: 600,
            maxRadiusPoints: 96,
            onlyOnMerge: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(RippleEchoPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDuration = #"{"isEnabled":true,"intensity":"normal","durationMs":50,"maxRadiusPoints":64,"onlyOnMerge":false}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(RippleEchoPreferencesSnapshot.self, from: invalidDuration))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "RippleEchoPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsRippleEchoPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = RippleEchoPreferencesSnapshot(
            isEnabled: true,
            intensity: .whisper,
            durationMs: 300,
            maxRadiusPoints: 40,
            onlyOnMerge: true
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsRippleEchoPreferencesStore.defaultStorageKey)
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
        let store = InMemoryRippleEchoPreferencesStore()
        let controller = RippleEchoPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setIntensity(.bold))
        XCTAssertEqual(controller.snapshot.intensity, .bold)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setIntensity(.bold))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setOnlyOnMerge(true))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertFalse(controller.snapshot.onlyOnMerge)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
