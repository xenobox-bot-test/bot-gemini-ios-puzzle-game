import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class ComboAndAchievementPolishTests: XCTestCase {
    func testComboBadgeCornerRadiusAndAccessibilityHint() {
        let inactive = MergeComboBadgeView(snapshot: MergeComboSnapshot(currentCombo: 0, bestCombo: 0))
        XCTAssertEqual(inactive.badgeCornerRadius, 10)
        XCTAssertEqual(
            inactive.badgeAccessibilityHint,
            "Chain consecutive merges to increase your bonus multiplier"
        )

        let active = MergeComboBadgeView(snapshot: MergeComboSnapshot(currentCombo: 3, bestCombo: 3))
        XCTAssertEqual(active.badgeCornerRadius, 10)
        XCTAssertEqual(active.badgeAccessibilityHint, "Current combo multiplier is active")
    }

    func testAchievementRowAccessibilityHintReflectsUnlockState() {
        guard let first = PlayerAchievementID.allCases.first,
              let second = PlayerAchievementID.allCases.dropFirst().first else {
            XCTFail("Expected at least two achievement IDs")
            return
        }
        let snapshot = PlayerAchievementSnapshot(
            unlockedRecords: [
                first: PlayerAchievementRecord(id: first, unlockedAt: Date(timeIntervalSince1970: 1_700_000_000))
            ]
        )
        let view = PlayerAchievementSummaryView(snapshot: snapshot)

        XCTAssertEqual(view.rowAccessibilityHint(for: first), "Achievement unlocked")
        XCTAssertEqual(view.rowAccessibilityHint(for: second), "Keep playing to unlock this achievement")
    }

    func testComboBadgeRenderedBorderWidthAndColorMatchState() {
        let inactive = MergeComboBadgeView(snapshot: MergeComboSnapshot(currentCombo: 0, bestCombo: 0))
        XCTAssertEqual(inactive.borderWidth, 0)
        XCTAssertEqual(inactive.renderedBorderWidth, 1)
        XCTAssertEqual(inactive.renderedBorderColor, Color.secondary.opacity(0.2))

        let active = MergeComboBadgeView(snapshot: MergeComboSnapshot(currentCombo: 3, bestCombo: 3))
        XCTAssertEqual(active.borderWidth, 1.5)
        XCTAssertEqual(active.renderedBorderWidth, 1.5)
        XCTAssertEqual(active.renderedBorderColor, active.tierAccentColor.opacity(0.7))
    }

    func testAchievementCardBorderMatchesAllUnlockedState() {
        let empty = PlayerAchievementSummaryView(snapshot: PlayerAchievementSnapshot())
        XCTAssertEqual(empty.cardBorderWidth, 1)
        XCTAssertEqual(empty.cardBorderColor, Color.secondary.opacity(0.2))

        var allRecords: [PlayerAchievementID: PlayerAchievementRecord] = [:]
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        for id in PlayerAchievementID.allCases {
            allRecords[id] = PlayerAchievementRecord(id: id, unlockedAt: now)
        }
        let complete = PlayerAchievementSummaryView(snapshot: PlayerAchievementSnapshot(unlockedRecords: allRecords))
        XCTAssertTrue(complete.isAllUnlocked)
        XCTAssertEqual(complete.cardBorderWidth, 1.5)
        XCTAssertEqual(complete.cardBorderColor, Color.green.opacity(0.55))
        XCTAssertEqual(complete.accessibilitySummary, "Achievements, all \(PlayerAchievementID.allCases.count) unlocked")
    }
}
#endif
