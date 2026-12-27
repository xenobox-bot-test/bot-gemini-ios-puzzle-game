import XCTest
@testable import PuzzleGameCore

final class ScoreFlashPreferencesTests: XCTestCase {
    func testSnapshotClampingThresholdAndFiniteOpacity() {
        let clamped = ScoreFlashPreferencesSnapshot(
            isEnabled: true,
            style: .pop,
            durationMs: 2500,
            pointsThreshold: 1,
            showFloatingDelta: false
        )
        XCTAssertEqual(clamped.durationMs, ScoreFlashBounds.maxDurationMs)
        XCTAssertEqual(clamped.pointsThreshold, ScoreFlashBounds.minPointsThreshold)
        XCTAssertTrue(clamped.shouldFlash(pointsGained: 4))
        XCTAssertFalse(clamped.shouldFlash(pointsGained: 3))

        let standard = ScoreFlashPreferencesSnapshot(durationMs: 400)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: .nan), 0)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: .infinity), 0)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: -10), 0)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: 0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: 200), 0.5, accuracy: 0.0001)
        XCTAssertEqual(standard.flashOpacity(elapsedMs: 400), 0)

        let disabled = ScoreFlashPreferencesSnapshot(isEnabled: false, pointsThreshold: 4)
        XCTAssertFalse(disabled.shouldFlash(pointsGained: 2048))
        XCTAssertEqual(disabled.flashOpacity(elapsedMs: 100), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = ScoreFlashPreferencesSnapshot(
            isEnabled: true,
            style: .shimmer,
            durationMs: 520,
            pointsThreshold: 256,
            showFloatingDelta: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(ScoreFlashPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidDuration = """
        {"isEnabled":true,"style":"pulse","durationMs":60,"pointsThreshold":64,"showFloatingDelta":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(ScoreFlashPreferencesSnapshot.self, from: invalidDuration))

        let invalidPoints = """
        {"isEnabled":true,"style":"pulse","durationMs":320,"pointsThreshold":8192,"showFloatingDelta":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(ScoreFlashPreferencesSnapshot.self, from: invalidPoints))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "ScoreFlashPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsScoreFlashPreferencesStore(userDefaults: defaults, storageKey: "test.scoreFlash")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = ScoreFlashPreferencesSnapshot(
            isEnabled: true,
            style: .pop,
            durationMs: 480,
            pointsThreshold: 128,
            showFloatingDelta: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.scoreFlash")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryScoreFlashPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = ScoreFlashPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.pulse))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.shimmer))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .pulse)

        XCTAssertTrue(controller.setDurationMs(600))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.durationMs, 600)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
