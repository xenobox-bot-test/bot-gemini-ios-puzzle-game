import XCTest
@testable import PuzzleGameCore

final class FriendChallengePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryFriendChallengePreferencesStore()
        let controller = FriendChallengePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.acceptScope, .friendsOnly)
        XCTAssertEqual(controller.snapshot.maxActiveChallenges, 5)
        XCTAssertEqual(controller.snapshot.autoDeclineAfterHours, 48)
        XCTAssertTrue(controller.snapshot.shareBoardSeedOnInvite)
        XCTAssertTrue(controller.snapshot.notifyOnChallengeResult)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAcceptScope(.friendsOnly))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMaxActiveChallenges(99))
        XCTAssertEqual(controller.snapshot.maxActiveChallenges, FriendChallengeBounds.maxActiveChallenges)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setAutoDeclineAfterHours(1))
        XCTAssertEqual(controller.snapshot.autoDeclineAfterHours, FriendChallengeBounds.minAutoDeclineHours)
    }

    func testChallengeAcceptanceAndAutoDecline() {
        let friendsOnly = FriendChallengePreferencesSnapshot.default
        XCTAssertTrue(friendsOnly.canAcceptChallenge(fromFriend: true, activeCount: 4))
        XCTAssertFalse(friendsOnly.canAcceptChallenge(fromFriend: true, activeCount: 5))
        XCTAssertFalse(friendsOnly.canAcceptChallenge(fromFriend: false, activeCount: 0))
        XCTAssertFalse(friendsOnly.canAcceptChallenge(fromFriend: true, activeCount: -1))
        XCTAssertFalse(friendsOnly.shouldAutoDecline(ageHours: 47))
        XCTAssertTrue(friendsOnly.shouldAutoDecline(ageHours: 48))

        let everyone = FriendChallengePreferencesSnapshot(acceptScope: .everyone, maxActiveChallenges: 10)
        XCTAssertTrue(everyone.canAcceptChallenge(fromFriend: false, activeCount: 9))

        let nobody = FriendChallengePreferencesSnapshot(acceptScope: .nobody, maxActiveChallenges: 10)
        XCTAssertFalse(nobody.canAcceptChallenge(fromFriend: true, activeCount: 0))
    }

    func testUserDefaultsRoundTripAndCorruptedCountDecoding() throws {
        let suiteName = "FriendChallengePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "friendChallenge.test"
        let store = UserDefaultsFriendChallengePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = FriendChallengePreferencesSnapshot(
            acceptScope: .everyone,
            maxActiveChallenges: 12,
            autoDeclineAfterHours: 72,
            shareBoardSeedOnInvite: false,
            notifyOnChallengeResult: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"acceptScope":"friendsOnly","maxActiveChallenges":50,"autoDeclineAfterHours":48,"shareBoardSeedOnInvite":true,"notifyOnChallengeResult":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case FriendChallengePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryFriendChallengePreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = FriendChallengePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setShareBoardSeedOnInvite(false))
        XCTAssertTrue(controller.snapshot.shareBoardSeedOnInvite)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
