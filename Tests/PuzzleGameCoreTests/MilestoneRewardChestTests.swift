import Foundation
import XCTest
@testable import PuzzleGameCore

final class MilestoneRewardChestTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.milestone.reward.chest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testUnlockClaimAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.milestone_reward_chest.v1"
        let store = UserDefaultsMilestoneRewardChestStore(userDefaults: defaults, key: key)
        let controller = MilestoneRewardChestController(store: store)

        XCTAssertFalse(controller.claimChest(.bronze))
        XCTAssertEqual(controller.lastError, .tierLocked)

        XCTAssertTrue(controller.addPoints(320))
        XCTAssertEqual(controller.snapshot.claimableTiers, [.bronze, .silver])

        XCTAssertTrue(controller.claimChest(.bronze))
        XCTAssertEqual(controller.snapshot.totalCoinsClaimed, 50)
        XCTAssertFalse(controller.claimChest(.bronze))
        XCTAssertEqual(controller.lastError, .alreadyClaimed)

        let reloaded = MilestoneRewardChestController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.claimChest(.silver))
        XCTAssertEqual(reloaded.snapshot.totalCoinsClaimed, 200)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, MilestoneRewardChestSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationOverflowAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.milestone_reward_chest.corrupt.v1"
        let broken = Data("broken".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsMilestoneRewardChestStore(userDefaults: defaults, key: key)
        let controller = MilestoneRewardChestController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.addPoints(100))
        XCTAssertFalse(controller.claimChest(.bronze))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let impossible = MilestoneRewardChestSnapshot(points: 50, claimedTiers: [.gold], totalCoinsClaimed: 350)
        let impossibleData = try JSONEncoder().encode(impossible)
        defaults.set(impossibleData, forKey: key)
        let impossibleController = MilestoneRewardChestController(store: store)
        XCTAssertEqual(impossibleController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), impossibleData)

        let overflowStore = InMemoryMilestoneRewardChestStore(
            initialSnapshot: MilestoneRewardChestSnapshot(points: Int.max - 5, claimedTiers: [], totalCoinsClaimed: Int.max - 10)
        )
        let overflowController = MilestoneRewardChestController(store: overflowStore)
        XCTAssertFalse(overflowController.addPoints(10))
        XCTAssertEqual(overflowController.lastError, .overflow)
        XCTAssertFalse(overflowController.claimChest(.bronze))
        XCTAssertEqual(overflowController.lastError, .overflow)
        XCTAssertFalse(overflowController.addPoints(-1))
        XCTAssertEqual(overflowController.lastError, .invalidPoints)
    }

    func testNoOpAddPointsSkipsSaveAndPreservesLastError() {
        final class CountingStore: MilestoneRewardChestStore {
            var stored: MilestoneRewardChestSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> MilestoneRewardChestSnapshot? {
                stored
            }

            func save(_ snapshot: MilestoneRewardChestSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = MilestoneRewardChestController(store: store)
        XCTAssertFalse(controller.addPoints(0))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = MilestoneRewardChestError.saveFailed
        XCTAssertFalse(controller.addPoints(120))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.addPoints(0))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.addPoints(120))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let locked = MilestoneRewardChestCardView(snapshot: MilestoneRewardChestSnapshot())
        XCTAssertEqual(locked.visualState, .locked)
        _ = locked.body

        var claimedTier: MilestoneRewardChestTier?
        let claimable = MilestoneRewardChestCardView(
            snapshot: MilestoneRewardChestSnapshot(points: 150),
            onClaim: { claimedTier = $0 }
        )
        XCTAssertEqual(claimable.visualState, .claimable)
        claimable.onClaim?(.bronze)
        XCTAssertEqual(claimedTier, .bronze)
        _ = claimable.body

        let allDone = MilestoneRewardChestCardView(
            snapshot: MilestoneRewardChestSnapshot(
                points: 2000,
                claimedTiers: Set(MilestoneRewardChestTier.allCases),
                totalCoinsClaimed: 1350
            )
        )
        XCTAssertEqual(allDone.visualState, .allClaimed)
        _ = allDone.body

        let banner = MilestoneRewardChestErrorBannerView(error: .alreadyClaimed, onReset: {})
        _ = banner.body
    }
    #endif
}
