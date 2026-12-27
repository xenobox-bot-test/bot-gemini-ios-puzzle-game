import XCTest
@testable import PuzzleGameCore

final class TournamentModePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryTournamentModePreferencesStore()
        let controller = TournamentModePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertTrue(controller.snapshot.entryRemindersEnabled)
        XCTAssertEqual(controller.snapshot.preferredBracketSize, .eight)
        XCTAssertEqual(controller.snapshot.matchTimeLimitSeconds, 180)
        XCTAssertFalse(controller.snapshot.autoReadyNextRound)
        XCTAssertTrue(controller.snapshot.hideOpponentScoreUntilEnd)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setPreferredBracketSize(.eight))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMatchTimeLimitSeconds(900))
        XCTAssertEqual(controller.snapshot.matchTimeLimitSeconds, TournamentModeBounds.maxMatchTimeLimitSeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setMatchTimeLimitSeconds(15))
        XCTAssertEqual(controller.snapshot.matchTimeLimitSeconds, TournamentModeBounds.minMatchTimeLimitSeconds)
    }

    func testBracketRoundsAndEstimatedDuration() {
        XCTAssertEqual(TournamentBracketSize.four.roundCount, 2)
        XCTAssertEqual(TournamentBracketSize.eight.roundCount, 3)
        XCTAssertEqual(TournamentBracketSize.sixteen.roundCount, 4)
        XCTAssertEqual(TournamentBracketSize.thirtyTwo.roundCount, 5)

        let snapshot = TournamentModePreferencesSnapshot(
            preferredBracketSize: .sixteen,
            matchTimeLimitSeconds: 150
        )
        XCTAssertEqual(snapshot.estimatedTotalDurationSeconds, 600)
        XCTAssertEqual(snapshot.estimatedTotalDurationMinutes, 10)

        let roundedUp = TournamentModePreferencesSnapshot(
            preferredBracketSize: .eight,
            matchTimeLimitSeconds: 90
        )
        XCTAssertEqual(roundedUp.estimatedTotalDurationSeconds, 270)
        XCTAssertEqual(roundedUp.estimatedTotalDurationMinutes, 5)
    }

    func testUserDefaultsRoundTripAndCorruptedLimitDecoding() throws {
        let suiteName = "TournamentModePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "tournamentMode.test"
        let store = UserDefaultsTournamentModePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = TournamentModePreferencesSnapshot(
            entryRemindersEnabled: false,
            preferredBracketSize: .thirtyTwo,
            matchTimeLimitSeconds: 240,
            autoReadyNextRound: true,
            hideOpponentScoreUntilEnd: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"entryRemindersEnabled":true,"preferredBracketSize":8,"matchTimeLimitSeconds":1200,"autoReadyNextRound":false,"hideOpponentScoreUntilEnd":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case TournamentModePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryTournamentModePreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = TournamentModePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setAutoReadyNextRound(true))
        XCTAssertFalse(controller.snapshot.autoReadyNextRound)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
