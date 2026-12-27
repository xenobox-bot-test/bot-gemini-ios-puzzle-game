import XCTest
@testable import PuzzleGameCore

final class DailyPlayLimitPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryDailyPlayLimitPreferencesStore()
        let controller = DailyPlayLimitPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.dailyLimitMinutes, 60)
        XCTAssertEqual(controller.snapshot.warningLeadMinutes, 10)
        XCTAssertTrue(controller.snapshot.allowFinishCurrentGame)
        XCTAssertFalse(controller.snapshot.requirePasscodeToExtend)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setWarningLeadMinutes(25))
        XCTAssertEqual(controller.snapshot.warningLeadMinutes, 25)
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.setDailyLimitMinutes(10))
        XCTAssertEqual(controller.snapshot.dailyLimitMinutes, 10)
        XCTAssertEqual(controller.snapshot.warningLeadMinutes, 10)

        XCTAssertTrue(controller.setDailyLimitMinutes(500))
        XCTAssertEqual(controller.snapshot.dailyLimitMinutes, DailyPlayLimitBounds.maxLimitMinutes)
    }

    func testRemainingMinutesWarningAndBlockingRules() {
        let disabled = DailyPlayLimitPreferencesSnapshot.default
        XCTAssertEqual(disabled.remainingMinutes(playedMinutes: 999), Int.max)
        XCTAssertFalse(disabled.shouldWarn(playedMinutes: 999))
        XCTAssertFalse(disabled.shouldBlockNewGame(playedMinutes: 999))

        let active = DailyPlayLimitPreferencesSnapshot(
            enabled: true,
            dailyLimitMinutes: 45,
            warningLeadMinutes: 10,
            allowFinishCurrentGame: true,
            requirePasscodeToExtend: false
        )
        XCTAssertEqual(active.remainingMinutes(playedMinutes: -5), 45)
        XCTAssertFalse(active.shouldWarn(playedMinutes: 30))
        XCTAssertTrue(active.shouldWarn(playedMinutes: 35))
        XCTAssertTrue(active.shouldWarn(playedMinutes: 44))
        XCTAssertFalse(active.shouldWarn(playedMinutes: 45))
        XCTAssertFalse(active.shouldBlockNewGame(playedMinutes: 44))
        XCTAssertTrue(active.shouldBlockNewGame(playedMinutes: 45))
    }

    func testUserDefaultsRoundTripAndCorruptedLeadDecoding() throws {
        let suiteName = "DailyPlayLimitPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "dailyPlayLimit.test"
        let store = UserDefaultsDailyPlayLimitPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = DailyPlayLimitPreferencesSnapshot(
            enabled: true,
            dailyLimitMinutes: 90,
            warningLeadMinutes: 15,
            allowFinishCurrentGame: false,
            requirePasscodeToExtend: true
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"dailyLimitMinutes":15,"warningLeadMinutes":20,"allowFinishCurrentGame":true,"requirePasscodeToExtend":false}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case DailyPlayLimitPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryDailyPlayLimitPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = DailyPlayLimitPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setRequirePasscodeToExtend(true))
        XCTAssertFalse(controller.snapshot.requirePasscodeToExtend)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
