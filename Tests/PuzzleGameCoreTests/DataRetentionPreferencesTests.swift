import XCTest
@testable import PuzzleGameCore

final class DataRetentionPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsAndNoOpSaveGuard() {
        let store = InMemoryDataRetentionPreferencesStore()
        let controller = DataRetentionPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.matchHistoryWindow, .days90)
        XCTAssertEqual(controller.snapshot.replayDataWindow, .days30)
        XCTAssertTrue(controller.snapshot.autoPurgeExpiredData)
        XCTAssertEqual(controller.snapshot.maxCompletedGamesToKeep, 500)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setMatchHistoryWindow(.days90))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setMatchHistoryWindow(.oneYear))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setMatchHistoryWindow(.oneYear))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testExpirationAndExcessGamePurgeEvaluation() {
        let active = DataRetentionPreferencesSnapshot(
            matchHistoryWindow: .days90,
            replayDataWindow: .days30,
            autoPurgeExpiredData: true,
            maxCompletedGamesToKeep: 200
        )
        XCTAssertFalse(active.shouldPurgeMatchHistory(ageDays: -5))
        XCTAssertFalse(active.shouldPurgeMatchHistory(ageDays: 90))
        XCTAssertTrue(active.shouldPurgeMatchHistory(ageDays: 91))
        XCTAssertFalse(active.shouldPurgeReplay(ageDays: 30))
        XCTAssertTrue(active.shouldPurgeReplay(ageDays: 31))
        XCTAssertEqual(active.excessCompletedGamesCount(currentCount: 150), 0)
        XCTAssertEqual(active.excessCompletedGamesCount(currentCount: 245), 45)

        let foreverDisabled = DataRetentionPreferencesSnapshot(
            matchHistoryWindow: .forever,
            replayDataWindow: .days30,
            autoPurgeExpiredData: false,
            maxCompletedGamesToKeep: 100
        )
        XCTAssertFalse(foreverDisabled.isExpired(ageDays: 10000, for: .forever))
        XCTAssertFalse(foreverDisabled.shouldPurgeReplay(ageDays: 365))
        XCTAssertEqual(foreverDisabled.excessCompletedGamesCount(currentCount: 500), 0)
    }

    @MainActor
    func testCapValidationAndPersistenceFailure() {
        let store = InMemoryDataRetentionPreferencesStore()
        let controller = DataRetentionPreferencesController(store: store)

        XCTAssertFalse(controller.setMaxCompletedGamesToKeep(10))
        XCTAssertEqual(controller.error, .invalidCompletedGamesCap(10))
        XCTAssertFalse(controller.setMaxCompletedGamesToKeep(9999))
        XCTAssertEqual(controller.error, .invalidCompletedGamesCap(9999))
        XCTAssertEqual(controller.snapshot.maxCompletedGamesToKeep, 500)

        XCTAssertTrue(controller.setMaxCompletedGamesToKeep(1000))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.maxCompletedGamesToKeep, 1000)

        store.saveError = .persistenceFailure("quota exceeded")
        XCTAssertFalse(controller.setReplayDataWindow(.days180))
        XCTAssertEqual(controller.snapshot.replayDataWindow, .days30)
        XCTAssertEqual(controller.error, .persistenceFailure("quota exceeded"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndOutOfBoundsDecodeRejection() {
        let suiteName = "DataRetentionPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.data_retention_preferences"
        let store = UserDefaultsDataRetentionPreferencesStore(userDefaults: defaults, key: key)
        let controller = DataRetentionPreferencesController(store: store)

        XCTAssertTrue(controller.setMatchHistoryWindow(.days180))
        XCTAssertTrue(controller.setReplayDataWindow(.oneYear))
        XCTAssertTrue(controller.setAutoPurgeExpiredData(false))
        XCTAssertTrue(controller.setMaxCompletedGamesToKeep(250))

        let reloaded = DataRetentionPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.matchHistoryWindow, .days180)
        XCTAssertEqual(reloaded.snapshot.replayDataWindow, .oneYear)
        XCTAssertFalse(reloaded.snapshot.autoPurgeExpiredData)
        XCTAssertEqual(reloaded.snapshot.maxCompletedGamesToKeep, 250)

        let invalidPayload = #"{"matchHistoryWindow":"days90","replayDataWindow":"days30","autoPurgeExpiredData":true,"maxCompletedGamesToKeep":5}"#
        defaults.set(Data(invalidPayload.utf8), forKey: key)

        let corrupted = DataRetentionPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setMaxCompletedGamesToKeep(500))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setMatchHistoryWindow(.forever))
        XCTAssertEqual(corrupted.snapshot.matchHistoryWindow, .forever)
    }
}
