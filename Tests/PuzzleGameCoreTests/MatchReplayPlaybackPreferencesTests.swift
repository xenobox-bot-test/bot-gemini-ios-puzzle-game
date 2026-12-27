import XCTest
@testable import PuzzleGameCore

final class MatchReplayPlaybackPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryMatchReplayPlaybackPreferencesStore()
        let controller = MatchReplayPlaybackPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.playbackSpeed, .normal)
        XCTAssertEqual(controller.snapshot.loopMode, .none)
        XCTAssertTrue(controller.snapshot.skipIdlePauses)
        XCTAssertEqual(controller.snapshot.skipIdleThresholdSeconds, 5)
        XCTAssertTrue(controller.snapshot.showMoveAnnotations)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPlaybackSpeed(.normal))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setPlaybackSpeed(.double))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setPlaybackSpeed(.double))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testEffectiveStepDurationWithSkipIdleAndNonFiniteInputs() {
        let skipping = MatchReplayPlaybackPreferencesSnapshot(
            playbackSpeed: .double,
            skipIdlePauses: true,
            skipIdleThresholdSeconds: 4
        )
        XCTAssertEqual(skipping.effectiveStepDuration(rawIntervalSeconds: -2), 0)
        XCTAssertEqual(skipping.effectiveStepDuration(rawIntervalSeconds: .nan), 0)
        XCTAssertEqual(skipping.effectiveStepDuration(rawIntervalSeconds: .infinity), 0)
        XCTAssertEqual(skipping.effectiveStepDuration(rawIntervalSeconds: 2), 1.0, accuracy: 0.0001)
        XCTAssertEqual(skipping.effectiveStepDuration(rawIntervalSeconds: 20), 2.0, accuracy: 0.0001)

        let noSkip = MatchReplayPlaybackPreferencesSnapshot(
            playbackSpeed: .half,
            skipIdlePauses: false,
            skipIdleThresholdSeconds: 4
        )
        XCTAssertEqual(noSkip.effectiveStepDuration(rawIntervalSeconds: 6), 12.0, accuracy: 0.0001)
    }

    @MainActor
    func testThresholdValidationAndPersistenceFailure() {
        let store = InMemoryMatchReplayPlaybackPreferencesStore()
        let controller = MatchReplayPlaybackPreferencesController(store: store)

        XCTAssertFalse(controller.setSkipIdleThresholdSeconds(0))
        XCTAssertEqual(controller.error, .invalidSkipThreshold(0))
        XCTAssertFalse(controller.setSkipIdleThresholdSeconds(45))
        XCTAssertEqual(controller.error, .invalidSkipThreshold(45))
        XCTAssertEqual(controller.snapshot.skipIdleThresholdSeconds, 5)

        XCTAssertTrue(controller.setSkipIdleThresholdSeconds(10))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.skipIdleThresholdSeconds, 10)

        store.saveError = .persistenceFailure("storage full")
        XCTAssertFalse(controller.setLoopMode(.repeatSingle))
        XCTAssertEqual(controller.snapshot.loopMode, .none)
        XCTAssertEqual(controller.error, .persistenceFailure("storage full"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndInvalidDecodeRejection() {
        let suiteName = "MatchReplayPlaybackPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.match_replay_playback_preferences"
        let store = UserDefaultsMatchReplayPlaybackPreferencesStore(userDefaults: defaults, key: key)
        let controller = MatchReplayPlaybackPreferencesController(store: store)

        XCTAssertTrue(controller.setPlaybackSpeed(.quadruple))
        XCTAssertTrue(controller.setLoopMode(.autoAdvanceNext))
        XCTAssertTrue(controller.setSkipIdlePauses(false))
        XCTAssertTrue(controller.setSkipIdleThresholdSeconds(12))
        XCTAssertTrue(controller.setShowMoveAnnotations(false))

        let reloaded = MatchReplayPlaybackPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.playbackSpeed, .quadruple)
        XCTAssertEqual(reloaded.snapshot.loopMode, .autoAdvanceNext)
        XCTAssertFalse(reloaded.snapshot.skipIdlePauses)
        XCTAssertEqual(reloaded.snapshot.skipIdleThresholdSeconds, 12)
        XCTAssertFalse(reloaded.snapshot.showMoveAnnotations)

        let invalidPayload = #"{"playbackSpeed":"normal","loopMode":"none","skipIdlePauses":true,"skipIdleThresholdSeconds":99,"showMoveAnnotations":true}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = MatchReplayPlaybackPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setPlaybackSpeed(.fast))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setLoopMode(.repeatSingle))
        XCTAssertEqual(corrupted.snapshot.loopMode, .repeatSingle)
    }

    func testEffectiveStepDurationPreventsHalfSpeedOverflow() {
        let noSkipHalfSpeed = MatchReplayPlaybackPreferencesSnapshot(
            playbackSpeed: .half,
            skipIdlePauses: false,
            skipIdleThresholdSeconds: 4
        )
        let scaled = noSkipHalfSpeed.effectiveStepDuration(rawIntervalSeconds: .greatestFiniteMagnitude)
        XCTAssertTrue(scaled.isFinite)
        XCTAssertEqual(scaled, .greatestFiniteMagnitude)

        let skipHalfSpeed = MatchReplayPlaybackPreferencesSnapshot(
            playbackSpeed: .half,
            skipIdlePauses: true,
            skipIdleThresholdSeconds: 4
        )
        XCTAssertEqual(
            skipHalfSpeed.effectiveStepDuration(rawIntervalSeconds: .greatestFiniteMagnitude),
            8.0,
            accuracy: 0.0001
        )
    }
}
