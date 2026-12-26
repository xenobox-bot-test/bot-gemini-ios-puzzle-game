import Foundation
import XCTest
@testable import PuzzleGameCore

final class MergeChainGoalTests: XCTestCase {
    func testSnapshotFallbackClampingAndProgress() {
        let fallback = MergeChainGoalSnapshot(
            isEnabled: true,
            targetChainLength: 9,
            bestChainInSession: -2,
            goalsCompletedCount: -5
        )
        XCTAssertEqual(fallback.targetChainLength, 3)
        XCTAssertEqual(fallback.bestChainInSession, 0)
        XCTAssertEqual(fallback.goalsCompletedCount, 0)
        XCTAssertEqual(fallback.progressRatio, 0)
        XCTAssertFalse(fallback.isTargetMet)

        let reached = MergeChainGoalSnapshot(
            isEnabled: true,
            targetChainLength: 4,
            bestChainInSession: 6,
            goalsCompletedCount: 2
        )
        XCTAssertEqual(reached.progressRatio, 1.0)
        XCTAssertTrue(reached.isTargetMet)
        XCTAssertEqual(reached.statusLabel, "Chain 4x reached")

        let disabled = MergeChainGoalSnapshot(isEnabled: false, targetChainLength: 2, bestChainInSession: 5)
        XCTAssertFalse(disabled.isTargetMet)
        XCTAssertEqual(disabled.progressRatio, 0)
        XCTAssertEqual(disabled.statusLabel, "Chain goal off")
    }

    func testControllerTransitionsAndBoundaryCases() {
        let controller = MergeChainGoalController()
        XCTAssertEqual(controller.snapshot, MergeChainGoalSnapshot())
        XCTAssertFalse(controller.setEnabled(true))
        XCTAssertFalse(controller.setTargetChainLength(1))
        XCTAssertFalse(controller.setTargetChainLength(3))
        XCTAssertFalse(controller.recordChain(0))
        XCTAssertFalse(controller.recordChain(-1))
        XCTAssertFalse(controller.resetSessionProgress())

        XCTAssertTrue(controller.setTargetChainLength(4))
        XCTAssertTrue(controller.recordChain(2))
        XCTAssertEqual(controller.snapshot.bestChainInSession, 2)
        XCTAssertEqual(controller.snapshot.goalsCompletedCount, 0)
        XCTAssertFalse(controller.recordChain(1))

        XCTAssertTrue(controller.recordChain(4))
        XCTAssertEqual(controller.snapshot.bestChainInSession, 4)
        XCTAssertEqual(controller.snapshot.goalsCompletedCount, 1)

        XCTAssertTrue(controller.recordChain(4))
        XCTAssertEqual(controller.snapshot.goalsCompletedCount, 2)

        XCTAssertTrue(controller.resetSessionProgress())
        XCTAssertEqual(controller.snapshot.bestChainInSession, 0)
        XCTAssertEqual(controller.snapshot.goalsCompletedCount, 2)
        XCTAssertEqual(controller.snapshot.targetChainLength, 4)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.recordChain(5))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "MergeChainGoalTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.merge_chain_goal.v1"

        let store = UserDefaultsMergeChainGoalStore(userDefaults: defaults, key: key)
        let controller = MergeChainGoalController(store: store)
        XCTAssertTrue(controller.setTargetChainLength(5))
        XCTAssertTrue(controller.recordChain(5))

        let reloaded = MergeChainGoalController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.targetChainLength, 5)
        XCTAssertEqual(reloaded.snapshot.bestChainInSession, 5)
        XCTAssertEqual(reloaded.snapshot.goalsCompletedCount, 1)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"targetChainLength":7,"bestChainInSession":0,"goalsCompletedCount":0}"#.utf8),
            Data(#"{"isEnabled":true,"targetChainLength":3,"bestChainInSession":-1,"goalsCompletedCount":0}"#.utf8),
            Data(#"{"isEnabled":true,"targetChainLength":3,"bestChainInSession":0,"goalsCompletedCount":-1}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = MergeChainGoalController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.setTargetChainLength(2))
            XCTAssertFalse(corrupted.recordChain(3))
            XCTAssertFalse(corrupted.resetSessionProgress())
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, MergeChainGoalSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let disabledCard = MergeChainGoalCardView(snapshot: MergeChainGoalSnapshot(isEnabled: false))
        XCTAssertEqual(disabledCard.visualState, .disabled)
        XCTAssertTrue(disabledCard.accessibilitySummary.contains("off"))
        _ = disabledCard.body

        var didToggle = false
        var selectedTarget: Int?
        let inProgressCard = MergeChainGoalCardView(
            snapshot: MergeChainGoalSnapshot(isEnabled: true, targetChainLength: 4, bestChainInSession: 2),
            onToggleEnabled: { didToggle = true },
            onSelectTarget: { selectedTarget = $0 }
        )
        XCTAssertEqual(inProgressCard.visualState, .inProgress)
        inProgressCard.onToggleEnabled?()
        inProgressCard.onSelectTarget?(5)
        XCTAssertTrue(didToggle)
        XCTAssertEqual(selectedTarget, 5)
        _ = inProgressCard.body

        let completedCard = MergeChainGoalCardView(
            snapshot: MergeChainGoalSnapshot(isEnabled: true, targetChainLength: 3, bestChainInSession: 3, goalsCompletedCount: 1)
        )
        XCTAssertEqual(completedCard.visualState, .completed)
        XCTAssertTrue(completedCard.accessibilitySummary.contains("reached"))
        _ = completedCard.body

        let errorBanner = MergeChainGoalErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
