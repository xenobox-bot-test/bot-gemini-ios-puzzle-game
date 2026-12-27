import XCTest
@testable import PuzzleGameCore

@MainActor
final class PlayerProfileIdentityTests: XCTestCase {
    func testNicknameNormalizationBadgeUnlockAndPersistenceRoundTrip() throws {
        let suiteName = "PlayerProfileIdentityTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsPlayerProfileIdentityStore(userDefaults: defaults)
        let controller = PlayerProfileIdentityController(store: store)

        XCTAssertEqual(controller.snapshot.nickname, "Player")
        XCTAssertEqual(controller.snapshot.avatarBadge, .spark)

        XCTAssertTrue(controller.setNickname("  Sky   Runner  "))
        XCTAssertEqual(controller.snapshot.nickname, "Sky Runner")

        XCTAssertTrue(controller.unlockBadge(.crown))
        XCTAssertTrue(controller.selectBadge(.crown))
        XCTAssertTrue(controller.setShowOnLeaderboard(false))

        let reloaded = PlayerProfileIdentityController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationLockedBadgeAndNoOpSaveGuards() {
        let store = InMemoryPlayerProfileIdentityStore()
        let controller = PlayerProfileIdentityController(store: store)

        XCTAssertTrue(controller.setNickname("Player"))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setNickname("A"))
        XCTAssertEqual(controller.lastError, .invalidNickname)
        XCTAssertFalse(controller.setNickname(String(repeating: "x", count: 21)))
        XCTAssertEqual(controller.lastError, .invalidNickname)
        XCTAssertFalse(controller.setNickname("Bad\nName"))
        XCTAssertEqual(controller.lastError, .invalidNickname)

        XCTAssertFalse(controller.selectBadge(.prism))
        XCTAssertEqual(controller.lastError, .lockedBadge)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.selectBadge(.leaf))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.selectBadge(.leaf))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "PlayerProfileIdentityCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.playerProfileIdentity.v1"
        defaults.set(Data("corrupt".utf8), forKey: key)

        let store = UserDefaultsPlayerProfileIdentityStore(userDefaults: defaults, key: key)
        let controller = PlayerProfileIdentityController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setNickname("Nova"))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.unlockBadge(.shield))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setNickname("Nova"))
        XCTAssertEqual(controller.snapshot.nickname, "Nova")
    }

    func testUserDefaultsRejectsLockedSelectedBadgeAsCorrupted() throws {
        let suiteName = "PlayerProfileIdentityLockedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.playerProfileIdentity.v1"
        let invalidSnapshot = PlayerProfileIdentitySnapshot(
            nickname: "Nova",
            avatarBadge: .crown,
            unlockedBadges: PlayerAvatarBadge.starterBadges,
            showOnLeaderboard: true
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsPlayerProfileIdentityStore(userDefaults: defaults, key: key)
        let controller = PlayerProfileIdentityController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }
}
