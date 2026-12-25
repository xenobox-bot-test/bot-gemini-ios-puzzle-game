import XCTest
@testable import PuzzleGameCore

final class MergeComboBadgeEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testInactiveAndSingleMergeHideMultiplierPillAndAccessibilityValue() {
        for combo in [0, 1] {
            let snapshot = MergeComboSnapshot(
                currentCombo: combo,
                bestCombo: combo,
                totalMoves: combo,
                totalMerges: combo,
                lastScoreGained: combo * 2
            )
            let view = MergeComboBadgeView(snapshot: snapshot)

            XCTAssertFalse(view.showsMultiplierPill)
            XCTAssertEqual(view.borderWidth, 0)
            XCTAssertEqual(view.accessibilityValue, "")
        }
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testActiveComboExposesTierAndMultiplierInAccessibilityValue() {
        let cases: [(Int, String)] = [
            (2, "Combo, \(MergeComboTier.heating.bonusMultiplierText)"),
            (4, "Hot Streak, \(MergeComboTier.hot.bonusMultiplierText)"),
            (6, "Blazing, \(MergeComboTier.blazing.bonusMultiplierText)"),
            (9, "Unstoppable, \(MergeComboTier.unstoppable.bonusMultiplierText)")
        ]

        for (combo, expectedValue) in cases {
            let snapshot = MergeComboSnapshot(
                currentCombo: combo,
                bestCombo: combo,
                totalMoves: combo,
                totalMerges: combo,
                lastScoreGained: combo * 4
            )
            let view = MergeComboBadgeView(snapshot: snapshot)

            XCTAssertTrue(view.showsMultiplierPill)
            XCTAssertEqual(view.borderWidth, 1.5)
            XCTAssertEqual(view.accessibilityValue, expectedValue)
        }
    }
    #endif
}
