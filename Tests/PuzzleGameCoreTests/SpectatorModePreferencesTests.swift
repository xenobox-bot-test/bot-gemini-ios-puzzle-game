import XCTest
@testable import PuzzleGameCore

final class SpectatorModePreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemorySpectatorModePreferencesStore()
        let controller = SpectatorModePreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.allowSpectators)
        XCTAssertEqual(controller.snapshot.accessScope, .friendsOnly)
        XCTAssertTrue(controller.snapshot.showMoveHistoryPanel)
        XCTAssertEqual(controller.snapshot.broadcastDelaySeconds, 15)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setAccessScope(.friendsOnly))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setBroadcastDelaySeconds(300))
        XCTAssertEqual(controller.snapshot.broadcastDelaySeconds, SpectatorModeBounds.maxBroadcastDelaySeconds)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setBroadcastDelaySeconds(-10))
        XCTAssertEqual(controller.snapshot.broadcastDelaySeconds, SpectatorModeBounds.minBroadcastDelaySeconds)
    }

    func testAccessEvaluationAndRealTimeFlag() {
        let disabled = SpectatorModePreferencesSnapshot.default
        XCTAssertFalse(disabled.canSpectate(isFriend: true, hasInviteCode: true))
        XCTAssertFalse(disabled.isRealTimeBroadcast)

        let friends = SpectatorModePreferencesSnapshot(
            allowSpectators: true,
            accessScope: .friendsOnly,
            showMoveHistoryPanel: true,
            broadcastDelaySeconds: 0
        )
        XCTAssertTrue(friends.canSpectate(isFriend: true, hasInviteCode: false))
        XCTAssertTrue(friends.canSpectate(isFriend: false, hasInviteCode: true))
        XCTAssertFalse(friends.canSpectate(isFriend: false, hasInviteCode: false))
        XCTAssertTrue(friends.isRealTimeBroadcast)

        let inviteOnly = SpectatorModePreferencesSnapshot(
            allowSpectators: true,
            accessScope: .inviteCodeOnly,
            broadcastDelaySeconds: 30
        )
        XCTAssertFalse(inviteOnly.canSpectate(isFriend: true, hasInviteCode: false))
        XCTAssertTrue(inviteOnly.canSpectate(isFriend: false, hasInviteCode: true))
        XCTAssertFalse(inviteOnly.isRealTimeBroadcast)

        let nobody = SpectatorModePreferencesSnapshot(
            allowSpectators: true,
            accessScope: .nobody,
            broadcastDelaySeconds: 0
        )
        XCTAssertFalse(nobody.canSpectate(isFriend: true, hasInviteCode: true))
        XCTAssertFalse(nobody.isRealTimeBroadcast)
    }

    func testUserDefaultsRoundTripAndCorruptedDelayDecoding() throws {
        let suiteName = "SpectatorModePreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "spectatorMode.test"
        let store = UserDefaultsSpectatorModePreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = SpectatorModePreferencesSnapshot(
            allowSpectators: true,
            accessScope: .inviteCodeOnly,
            showMoveHistoryPanel: false,
            broadcastDelaySeconds: 45
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"allowSpectators":true,"accessScope":"friendsOnly","showMoveHistoryPanel":true,"broadcastDelaySeconds":180}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case SpectatorModePreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemorySpectatorModePreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = SpectatorModePreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setAllowSpectators(true))
        XCTAssertFalse(controller.snapshot.allowSpectators)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
