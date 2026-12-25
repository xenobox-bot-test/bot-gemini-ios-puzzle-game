import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class ComboStreakAccessibilityTests: XCTestCase {
    func testComboStreakBadgeVoiceOverAndPersonalBest() {
        let idle = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 0, bestCombo: 4))
        XCTAssertEqual(idle.visualState, .idle)
        XCTAssertFalse(idle.isPersonalBest)
        XCTAssertEqual(idle.accessibilityLabel, "Best combo streak: times 4")
        XCTAssertEqual(idle.accessibilityHint, "Merge tiles consecutively to start a combo streak")

        let active = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 3, bestCombo: 5))
        XCTAssertEqual(active.visualState, .active)
        XCTAssertFalse(active.isPersonalBest)
        XCTAssertTrue(active.accessibilityLabel.contains("times 3"))
        XCTAssertFalse(active.accessibilityLabel.contains("personal best"))
        XCTAssertEqual(active.accessibilityHint, "Keep merging tiles to extend your combo streak")

        let best = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 5, bestCombo: 5))
        XCTAssertEqual(best.visualState, .personalBest)
        XCTAssertTrue(best.isPersonalBest)
        XCTAssertTrue(best.accessibilityLabel.contains("personal best"))
        XCTAssertEqual(best.accessibilityHint, "Personal best combo active. Keep merging tiles to set a new record")
    }

    func testComboStreakErrorBannerAccessibilitySummary() {
        let banner = ComboStreakErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Combo streak error: \(ComboStreakError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore combo streak tracking")
    }
}
#endif
