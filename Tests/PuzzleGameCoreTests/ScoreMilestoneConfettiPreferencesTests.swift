import XCTest
@testable import PuzzleGameCore

final class ScoreMilestoneConfettiPreferencesTests: XCTestCase {
    func testSnapshotClampingMilestoneAndFiniteParticles() {
        let clamped = ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: true,
            style: .spark,
            pointInterval: 50000,
            durationMs: 100,
            reduceInLowPowerMode: true
        )
        XCTAssertEqual(clamped.pointInterval, ScoreMilestoneConfettiBounds.maxPointInterval)
        XCTAssertEqual(clamped.durationMs, ScoreMilestoneConfettiBounds.minDurationMs)
        XCTAssertFalse(clamped.didCrossMilestone(previousScore: 9500, newScore: 9999))
        XCTAssertTrue(clamped.didCrossMilestone(previousScore: 9500, newScore: 10000))
        XCTAssertEqual(clamped.particleCount(baseCount: .nan, isLowPowerMode: false), 0)
        XCTAssertEqual(clamped.particleCount(baseCount: .infinity, isLowPowerMode: false), 0)
        XCTAssertEqual(clamped.particleCount(baseCount: .greatestFiniteMagnitude, isLowPowerMode: false), 0)
        XCTAssertEqual(clamped.particleCount(baseCount: 100, isLowPowerMode: false), 80)
        XCTAssertEqual(clamped.particleCount(baseCount: 100, isLowPowerMode: true), 32)

        let disabled = ScoreMilestoneConfettiPreferencesSnapshot(isEnabled: false, pointInterval: 500)
        XCTAssertFalse(disabled.didCrossMilestone(previousScore: 0, newScore: 5000))
        XCTAssertEqual(disabled.particleCount(baseCount: 100, isLowPowerMode: false), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: true,
            style: .minimal,
            pointInterval: 1500,
            durationMs: 900,
            reduceInLowPowerMode: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(ScoreMilestoneConfettiPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidInterval = """
        {"isEnabled":true,"style":"classic","pointInterval":100,"durationMs":1200,"reduceInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(ScoreMilestoneConfettiPreferencesSnapshot.self, from: invalidInterval))

        let invalidDuration = """
        {"isEnabled":true,"style":"classic","pointInterval":2000,"durationMs":9000,"reduceInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(ScoreMilestoneConfettiPreferencesSnapshot.self, from: invalidDuration))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "ScoreMilestoneConfettiPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsScoreMilestoneConfettiPreferencesStore(userDefaults: defaults, storageKey: "test.confetti")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = ScoreMilestoneConfettiPreferencesSnapshot(
            isEnabled: true,
            style: .spark,
            pointInterval: 3000,
            durationMs: 1800,
            reduceInLowPowerMode: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.confetti")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryScoreMilestoneConfettiPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = ScoreMilestoneConfettiPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setStyle(.classic))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setStyle(.spark))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.style, .classic)

        XCTAssertTrue(controller.setPointInterval(4000))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.pointInterval, 4000)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
