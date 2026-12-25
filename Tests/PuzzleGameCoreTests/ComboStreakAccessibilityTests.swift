import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class ComboStreakAccessibilityTests: XCTestCase {
    func testComboStreakBadgeVoiceOverAndPersonalBest() {
        let idle = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 0, bestCombo: 4))
        XCTAssertFalse(idle.isPersonalBest)
        XCTAssertEqual(idle.accessibilityLabel, "Best combo streak: times 4")
        XCTAssertEqual(idle.accessibilityHint, "Merge tiles consecutively to start a combo streak")

        let active = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 3, bestCombo: 5))
        XCTAssertFalse(active.isPersonalBest)
        XCTAssertTrue(active.accessibilityLabel.contains("times 3"))
        XCTAssertFalse(active.accessibilityLabel.contains("personal best"))

        let best = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 5, bestCombo: 5))
        XCTAssertTrue(best.isPersonalBest)
        XCTAssertTrue(best.accessibilityLabel.contains("personal best"))
        XCTAssertEqual(best.accessibilityHint, "Keep merging tiles to extend your combo streak")
    }

    func testComboStreakErrorBannerAccessibilitySummary() {
        let banner = ComboStreakErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Combo streak error: \(ComboStreakError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore combo streak tracking")
    }
}
#endif
