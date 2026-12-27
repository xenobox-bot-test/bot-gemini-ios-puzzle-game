import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameCoinWalletTests: XCTestCase {
    func testCreditDebitAndLedgerCap() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = CoinWalletSnapshot(balance: 100, lifetimeEarned: 100)

        XCTAssertTrue(snapshot.credit(50, kind: .gameReward, at: start))
        XCTAssertEqual(snapshot.balance, 150)
        XCTAssertEqual(snapshot.lifetimeEarned, 150)

        XCTAssertTrue(snapshot.debit(40, kind: .hintPurchase, at: start.addingTimeInterval(10)))
        XCTAssertEqual(snapshot.balance, 110)
        XCTAssertEqual(snapshot.lifetimeSpent, 40)

        XCTAssertFalse(snapshot.debit(200, kind: .powerUpPurchase, at: start.addingTimeInterval(20)))
        XCTAssertEqual(snapshot.balance, 110)
        XCTAssertFalse(snapshot.credit(0, kind: .dailyBonus, at: start))

        for index in 0..<60 {
            snapshot.credit(1, kind: .adjustment, at: start.addingTimeInterval(Double(index)))
        }
        XCTAssertEqual(snapshot.transactions.count, CoinWalletSnapshot.maxTransactionCount)
        XCTAssertEqual(snapshot.recentTransactions.first?.balanceAfter, snapshot.balance)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "GameCoinWalletTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.coin_wallet.v1"
        let store = UserDefaultsCoinWalletStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var snapshot = CoinWalletSnapshot(balance: 25, lifetimeEarned: 25)
        snapshot.credit(75, kind: .milestoneBonus, at: start)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("corrupt".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? CoinWalletError, .corruptedData)
        }

        let future = CoinWalletSnapshot(schemaVersion: 9, balance: 10)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? CoinWalletError, .unsupportedSchemaVersion(9))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerErrorsAndRecovery() {
        let store = InMemoryCoinWalletStore()
        let controller = CoinWalletController(store: store, startingBalance: 20)

        XCTAssertFalse(controller.earn(0))
        XCTAssertEqual(controller.lastError, .invalidAmount)

        XCTAssertFalse(controller.spend(50, kind: .powerUpPurchase))
        XCTAssertEqual(controller.lastError, .insufficientFunds(required: 50, available: 20))

        XCTAssertTrue(controller.earn(40, kind: .dailyBonus))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.balance, 60)

        XCTAssertTrue(controller.spend(25, kind: .hintPurchase))
        XCTAssertEqual(controller.snapshot.balance, 35)

        controller.reset(startingBalance: 10)
        XCTAssertEqual(controller.snapshot.balance, 10)
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        let suiteName = "GameCoinWalletTests.guards.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.coin_wallet.corrupt.v1"
        defaults.set(Data("corrupt".utf8), forKey: key)
        let corruptStore = UserDefaultsCoinWalletStore(userDefaults: defaults, key: key)
        let corruptController = CoinWalletController(store: corruptStore, startingBalance: 50)
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        corruptController.clearError()
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        XCTAssertFalse(corruptController.earn(25, kind: .dailyBonus))
        XCTAssertFalse(corruptController.spend(10, kind: .hintPurchase))
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        XCTAssertEqual(corruptController.snapshot.balance, 50)
        XCTAssertEqual(defaults.data(forKey: key), Data("corrupt".utf8))

        final class FailingSaveStore: CoinWalletStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored: CoinWalletSnapshot?

            func load() throws -> CoinWalletSnapshot? {
                stored
            }

            func save(_ snapshot: CoinWalletSnapshot) throws {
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
        let controller = CoinWalletController(store: failingStore, startingBalance: 100)
        XCTAssertTrue(controller.earn(50, kind: .gameReward))
        XCTAssertEqual(controller.snapshot.balance, 150)

        failingStore.shouldFail = true
        XCTAssertFalse(controller.earn(25, kind: .milestoneBonus))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.balance, 150)
        XCTAssertEqual(controller.snapshot.lifetimeEarned, 150)
        XCTAssertFalse(controller.spend(40, kind: .powerUpPurchase))
        XCTAssertEqual(controller.snapshot.balance, 150)
        XCTAssertEqual(controller.snapshot.lifetimeSpent, 0)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCoinWalletBadgeViewFormatting() {
        let snapshot = CoinWalletSnapshot(balance: 1250, lifetimeEarned: 1250)
        let badge = CoinWalletBadgeView(snapshot: snapshot)
        XCTAssertEqual(badge.formattedBalance, "1,250")
        XCTAssertEqual(badge.accessibilityLabel, "1,250 coins available")
    }
    #endif
}
