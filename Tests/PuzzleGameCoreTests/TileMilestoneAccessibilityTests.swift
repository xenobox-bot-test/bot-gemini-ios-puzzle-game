import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class TileMilestoneAccessibilityTests: XCTestCase {
    func testMilestoneBannerAccessibilityHints() {
        let notice = TileMilestoneUnlockNotice(
            milestone: .tile1024,
            reachedAt: Date(timeIntervalSince1970: 1_700_000_000),
            bestScoreAtReach: 12000,
            boardSize: .fourByFour
        )
        let staticBanner = TileMilestoneUnlockBannerView(notice: notice)
        XCTAssertEqual(staticBanner.accessibilityHint, "New tile milestone unlocked")

        var dismissed = false
        let dismissibleBanner = TileMilestoneUnlockBannerView(notice: notice, onDismiss: { dismissed = true })
        XCTAssertEqual(dismissibleBanner.accessibilityHint, "Double-tap Dismiss to close this milestone banner")
        dismissibleBanner.onDismiss?()
        XCTAssertTrue(dismissed)
    }

    func testMilestoneErrorBannerAccessibilityLabelAndHint() {
        let banner = TileMilestoneStoreErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilityLabel, "Tile milestone storage error. \(TileMilestoneStoreError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore saved tile milestones")
    }
}
#endif
