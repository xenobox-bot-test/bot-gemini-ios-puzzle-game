import XCTest
@testable import PuzzleGameCore

final class MovePaceMetronomePreferencesTests: XCTestCase {
    func testSnapshotClampingAndFinitePaceEvaluation() {
        let clamped = MovePaceMetronomePreferencesSnapshot(
            isEnabled: true,
            cue: .tick,
            targetBPM: 200,
            tolerancePercent: 1,
            disableInLowPowerMode: true
        )
        XCTAssertEqual(clamped.targetBPM, MovePaceMetronomeBounds.maxTargetBPM)
        XCTAssertEqual(clamped.tolerancePercent, MovePaceMetronomeBounds.minTolerancePercent)
        XCTAssertEqual(clamped.beatIntervalSeconds(), 0.5, accuracy: 0.0001)
        XCTAssertFalse(clamped.isWithinPace(moveDurationSeconds: .nan, isLowPowerMode: false))
        XCTAssertFalse(clamped.isWithinPace(moveDurationSeconds: .infinity, isLowPowerMode: false))
        XCTAssertTrue(clamped.isWithinPace(moveDurationSeconds: 0.52, isLowPowerMode: false))
        XCTAssertFalse(clamped.isWithinPace(moveDurationSeconds: 0.6, isLowPowerMode: false))
        XCTAssertFalse(clamped.isWithinPace(moveDurationSeconds: 0.5, isLowPowerMode: true))

        let disabled = MovePaceMetronomePreferencesSnapshot(isEnabled: false, targetBPM: 60)
        XCTAssertFalse(disabled.isWithinPace(moveDurationSeconds: 1.0, isLowPowerMode: false))
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = MovePaceMetronomePreferencesSnapshot(
            isEnabled: true,
            cue: .subtleFlash,
            targetBPM: 60,
            tolerancePercent: 20,
            disableInLowPowerMode: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(MovePaceMetronomePreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidBPM = """
        {"isEnabled":true,"cue":"tick","targetBPM":5,"tolerancePercent":15,"disableInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(MovePaceMetronomePreferencesSnapshot.self, from: invalidBPM))

        let invalidTolerance = """
        {"isEnabled":true,"cue":"tick","targetBPM":50,"tolerancePercent":50,"disableInLowPowerMode":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(MovePaceMetronomePreferencesSnapshot.self, from: invalidTolerance))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "MovePaceMetronomePreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsMovePaceMetronomePreferencesStore(userDefaults: defaults, storageKey: "test.metronome")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = MovePaceMetronomePreferencesSnapshot(
            isEnabled: true,
            cue: .tick,
            targetBPM: 75,
            tolerancePercent: 10,
            disableInLowPowerMode: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.metronome")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryMovePaceMetronomePreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = MovePaceMetronomePreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setCue(.hapticPulse))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setCue(.tick))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.cue, .hapticPulse)

        XCTAssertTrue(controller.setTargetBPM(80))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.targetBPM, 80)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
