import XCTest
@testable import PuzzleGameCore

final class ReplayRecordingPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryReplayRecordingPreferencesStore()
        let controller = ReplayRecordingPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.enabled)
        XCTAssertTrue(controller.snapshot.recordNewBestOnly)
        XCTAssertEqual(controller.snapshot.maxSavedReplays, 10)
        XCTAssertTrue(controller.snapshot.includeMoveTimestamps)
        XCTAssertEqual(controller.snapshot.compressionQuality, .balanced)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMaxSavedReplays(99))
        XCTAssertEqual(controller.snapshot.maxSavedReplays, ReplayRecordingBounds.maxSavedReplays)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMaxSavedReplays(0))
        XCTAssertEqual(controller.snapshot.maxSavedReplays, ReplayRecordingBounds.minSavedReplays)
    }

    func testShouldRecordAndSizeEstimate() {
        let newBest = ReplayRecordingPreferencesSnapshot.default
        XCTAssertFalse(newBest.shouldRecordMatch(score: 1000, previousBest: 1000))
        XCTAssertTrue(newBest.shouldRecordMatch(score: 1001, previousBest: 1000))
        XCTAssertEqual(newBest.estimatedReplayKilobytes(moveCount: 100), 29.0, accuracy: 0.001)
        XCTAssertEqual(newBest.estimatedReplayKilobytes(moveCount: 0), 0.0, accuracy: 0.001)

        let recordAll = ReplayRecordingPreferencesSnapshot(
            enabled: true,
            recordNewBestOnly: false,
            maxSavedReplays: 20,
            includeMoveTimestamps: false,
            compressionQuality: .compact
        )
        XCTAssertFalse(recordAll.shouldRecordMatch(score: 0, previousBest: 1000))
        XCTAssertTrue(recordAll.shouldRecordMatch(score: 200, previousBest: 1000))
        XCTAssertEqual(recordAll.estimatedReplayKilobytes(moveCount: 100), 12.0, accuracy: 0.001)

        let disabled = ReplayRecordingPreferencesSnapshot(enabled: false)
        XCTAssertFalse(disabled.shouldRecordMatch(score: 5000, previousBest: 100))
        XCTAssertEqual(disabled.estimatedReplayKilobytes(moveCount: 100), 0.0, accuracy: 0.001)
    }

    func testUserDefaultsRoundTripAndCorruptedCountDecoding() throws {
        let suiteName = "ReplayRecordingPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "replayRecording.test"
        let store = UserDefaultsReplayRecordingPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = ReplayRecordingPreferencesSnapshot(
            enabled: true,
            recordNewBestOnly: false,
            maxSavedReplays: 25,
            includeMoveTimestamps: false,
            compressionQuality: .high
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"recordNewBestOnly":true,"maxSavedReplays":50,"includeMoveTimestamps":true,"compressionQuality":"balanced"}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case ReplayRecordingPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryReplayRecordingPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = ReplayRecordingPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setCompressionQuality(.high))
        XCTAssertEqual(controller.snapshot.compressionQuality, .balanced)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
