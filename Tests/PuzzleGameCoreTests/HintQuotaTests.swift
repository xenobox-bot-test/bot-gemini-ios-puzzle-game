import Foundation
import XCTest
@testable import PuzzleGameCore

final class HintQuotaTests: XCTestCase {
    func testConsumeRechargeAndExhaustion() {
        let config = HintQuotaConfig(maxHints: 2, rechargeIntervalSeconds: 60)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: start)

        XCTAssertTrue(snapshot.consume(at: start, config: config))
        XCTAssertTrue(snapshot.consume(at: start, config: config))
        XCTAssertFalse(snapshot.consume(at: start, config: config))
        XCTAssertEqual(snapshot.availableHints, 0)
        XCTAssertEqual(snapshot.totalHintsUsed, 2)
        XCTAssertEqual(snapshot.secondsUntilNextHint(at: start.addingTimeInterval(15), config: config), 45)

        snapshot.refresh(at: start.addingTimeInterval(60), config: config)
        XCTAssertEqual(snapshot.availableHints, 1)

        snapshot.refresh(at: start.addingTimeInterval(300), config: config)
        XCTAssertEqual(snapshot.availableHints, 2)
        XCTAssertTrue(snapshot.isFull)
        XCTAssertEqual(snapshot.secondsUntilNextHint(at: start.addingTimeInterval(300), config: config), 0)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "HintQuotaTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.hint_quota.v1"
        let store = UserDefaultsHintQuotaStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let snapshot = HintQuotaSnapshot(availableHints: 3, maxHints: 5, lastRechargeAt: start, totalHintsUsed: 2)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("oops".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? HintQuotaError, .corruptedData)
        }

        let future = HintQuotaSnapshot(schemaVersion: 8, maxHints: 5, lastRechargeAt: start)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? HintQuotaError, .unsupportedSchemaVersion(8))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerExhaustionAndBonusRecovery() {
        let store = InMemoryHintQuotaStore()
        let config = HintQuotaConfig(maxHints: 1, rechargeIntervalSeconds: 120)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let controller = HintQuotaController(store: store, config: config, referenceDate: start)

        XCTAssertTrue(controller.consumeHint(at: start))
        XCTAssertFalse(controller.consumeHint(at: start))
        XCTAssertEqual(controller.lastError, .exhausted)

        controller.grantBonusHints(1, at: start)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.availableHints, 1)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHintQuotaBadgeViewFormatting() {
        let snapshot = HintQuotaSnapshot(availableHints: 2, maxHints: 5)
        let badge = HintQuotaBadgeView(snapshot: snapshot, countdownSeconds: 125)
        XCTAssertEqual(badge.quotaText, "2/5")
        XCTAssertEqual(badge.formattedCountdown, "2:05")
        XCTAssertEqual(badge.accessibilityLabel, "2 of 5 hints available, next hint in 2:05")
    }
    #endif

    func testSecondsUntilNextHintAtExactBoundaryAndFullPendingRecharge() {
        let config = HintQuotaConfig(maxHints: 2, rechargeIntervalSeconds: 60)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: start)
        XCTAssertTrue(snapshot.consume(at: start, config: config))
        XCTAssertTrue(snapshot.consume(at: start, config: config))

        XCTAssertEqual(snapshot.secondsUntilNextHint(at: start.addingTimeInterval(60), config: config), 0)
        XCTAssertEqual(snapshot.secondsUntilNextHint(at: start.addingTimeInterval(130), config: config), 0)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        let suiteName = "HintQuotaTests.guards.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let config = HintQuotaConfig(maxHints: 3, rechargeIntervalSeconds: 60)
        let key = "test.hint_quota.corrupt.v1"
        defaults.set(Data("oops".utf8), forKey: key)
        let corruptStore = UserDefaultsHintQuotaStore(userDefaults: defaults, key: key)
        let corruptController = HintQuotaController(store: corruptStore, config: config, referenceDate: start)
        XCTAssertEqual(corruptController.lastError, .corruptedData)

        corruptController.refresh(at: start.addingTimeInterval(120))
        XCTAssertFalse(corruptController.consumeHint(at: start.addingTimeInterval(120)))
        corruptController.grantBonusHints(2, at: start.addingTimeInterval(120))
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        XCTAssertEqual(corruptController.snapshot.availableHints, 3)
        XCTAssertEqual(defaults.data(forKey: key), Data("oops".utf8))

        final class FailingSaveStore: HintQuotaStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored: HintQuotaSnapshot?

            func load() throws -> HintQuotaSnapshot? {
                stored
            }

            func save(_ snapshot: HintQuotaSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let failingStore = FailingSaveStore()
        let controller = HintQuotaController(store: failingStore, config: config, referenceDate: start)
        XCTAssertTrue(controller.consumeHint(at: start))
        XCTAssertEqual(controller.snapshot.availableHints, 2)

        failingStore.shouldFail = true
        XCTAssertFalse(controller.consumeHint(at: start))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.availableHints, 2)
        controller.grantBonusHints(1, at: start)
        XCTAssertEqual(controller.snapshot.availableHints, 2)
        controller.refresh(at: start.addingTimeInterval(120))
        XCTAssertEqual(controller.snapshot.availableHints, 2)
    }
}
