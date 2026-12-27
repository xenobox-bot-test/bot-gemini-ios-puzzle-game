import XCTest
@testable import PuzzleGameCore

final class BreathPacerPreferencesTests: XCTestCase {
    func testDefaultSnapshotMatchesRelaxedPatternTiming() {
        let snapshot = BreathPacerPreferencesSnapshot.default
        XCTAssertEqual(snapshot.pattern, .relaxed)
        XCTAssertEqual(snapshot.inhaleSeconds, snapshot.pattern.recommendedInhaleSeconds)
        XCTAssertEqual(snapshot.holdSeconds, snapshot.pattern.recommendedHoldSeconds)
        XCTAssertEqual(snapshot.exhaleSeconds, snapshot.pattern.recommendedExhaleSeconds)
        XCTAssertEqual(snapshot.totalCycleSeconds(), 8)
    }

    func testSnapshotClampsOutOfRangeValues() {
        let low = BreathPacerPreferencesSnapshot(
            isEnabled: true,
            pattern: .relaxed,
            inhaleSeconds: 0,
            holdSeconds: -3,
            exhaleSeconds: 1,
            showGuideRing: false
        )
        XCTAssertEqual(low.inhaleSeconds, BreathPacerBounds.minInhaleSeconds)
        XCTAssertEqual(low.holdSeconds, BreathPacerBounds.minHoldSeconds)
        XCTAssertEqual(low.exhaleSeconds, BreathPacerBounds.minExhaleSeconds)

        let high = BreathPacerPreferencesSnapshot(
            isEnabled: true,
            pattern: .box,
            inhaleSeconds: 50,
            holdSeconds: 50,
            exhaleSeconds: 50,
            showGuideRing: true
        )
        XCTAssertEqual(high.inhaleSeconds, BreathPacerBounds.maxInhaleSeconds)
        XCTAssertEqual(high.holdSeconds, BreathPacerBounds.maxHoldSeconds)
        XCTAssertEqual(high.exhaleSeconds, BreathPacerBounds.maxExhaleSeconds)
    }

    func testPhaseAndExpansionAcrossCycleAndNonFiniteInputs() {
        let snapshot = BreathPacerPreferencesSnapshot(
            isEnabled: true,
            pattern: .calm,
            inhaleSeconds: 4,
            holdSeconds: 2,
            exhaleSeconds: 4,
            showGuideRing: true
        )
        XCTAssertEqual(snapshot.totalCycleSeconds(), 10)
        XCTAssertEqual(snapshot.currentPhase(elapsedSeconds: 0), .inhale)
        XCTAssertEqual(snapshot.currentPhase(elapsedSeconds: 2), .inhale)
        XCTAssertEqual(snapshot.phaseExpansion(elapsedSeconds: 2), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.currentPhase(elapsedSeconds: 4), .hold)
        XCTAssertEqual(snapshot.phaseExpansion(elapsedSeconds: 5), 1.0, accuracy: 1e-9)
        XCTAssertEqual(snapshot.currentPhase(elapsedSeconds: 8), .exhale)
        XCTAssertEqual(snapshot.phaseExpansion(elapsedSeconds: 8), 0.5, accuracy: 1e-9)
        XCTAssertEqual(snapshot.currentPhase(elapsedSeconds: 12), .inhale)
        XCTAssertNil(snapshot.currentPhase(elapsedSeconds: .nan))
        XCTAssertNil(snapshot.currentPhase(elapsedSeconds: .infinity))
        XCTAssertNil(snapshot.currentPhase(elapsedSeconds: -1))
        XCTAssertEqual(snapshot.phaseExpansion(elapsedSeconds: .nan), 0)
        XCTAssertEqual(snapshot.phaseExpansion(elapsedSeconds: .infinity), 0)
    }

    func testCodableRoundTripAndInvalidRangeRejection() throws {
        let original = BreathPacerPreferencesSnapshot(
            isEnabled: true,
            pattern: .box,
            inhaleSeconds: 4,
            holdSeconds: 4,
            exhaleSeconds: 4,
            showGuideRing: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(BreathPacerPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidInhale = #"{"isEnabled":true,"pattern":"box","inhaleSeconds":1,"holdSeconds":4,"exhaleSeconds":4,"showGuideRing":true}"#.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(BreathPacerPreferencesSnapshot.self, from: invalidInhale))
    }

    func testUserDefaultsStorePersistenceAndCorruptionHandling() throws {
        let suiteName = "BreathPacerPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsBreathPacerPreferencesStore(userDefaults: defaults)
        XCTAssertNil(try store.load().get())

        let snapshot = BreathPacerPreferencesSnapshot(
            isEnabled: true,
            pattern: .calm,
            inhaleSeconds: 4,
            holdSeconds: 2,
            exhaleSeconds: 6,
            showGuideRing: false
        )
        XCTAssertNoThrow(try store.save(snapshot).get())
        XCTAssertEqual(try store.load().get(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsBreathPacerPreferencesStore.defaultStorageKey)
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
        let store = InMemoryBreathPacerPreferencesStore()
        let controller = BreathPacerPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPattern(.box))
        XCTAssertEqual(controller.snapshot.holdSeconds, 4)
        XCTAssertEqual(store.saveCount, 1)

        XCTAssertTrue(controller.setPattern(.box))
        XCTAssertEqual(store.saveCount, 1)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertFalse(controller.snapshot.isEnabled)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(store.clearCount, 1)
    }
}
