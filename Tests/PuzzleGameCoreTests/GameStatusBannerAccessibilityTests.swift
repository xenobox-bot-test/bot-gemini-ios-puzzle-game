import Foundation
import XCTest
@testable import PuzzleGameCore

final class GameStatusBannerAccessibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSaveErrorBannerProvidesSaveErrorAccessibilityLabels() {
        let banner = GameStatusBanner(
            kind: .saveError,
            message: "Could not save your progress."
        )
        let view = GameStatusBannerView(banner: banner, onDismiss: {})

        XCTAssertEqual(view.accessibilityLabel, "Save error: Could not save your progress.")
        XCTAssertEqual(view.dismissButtonAccessibilityLabel, "Dismiss save error")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRestoreFallbackBannerProvidesRestoreNoticeAccessibilityLabels() {
        let banner = GameStatusBanner(
            kind: .restoreFallback,
            message: "Saved game was corrupted. Started a new game."
        )
        let view = GameStatusBannerView(banner: banner, onDismiss: {})

        XCTAssertEqual(view.accessibilityLabel, "Restore notice: Saved game was corrupted. Started a new game.")
        XCTAssertEqual(view.dismissButtonAccessibilityLabel, "Dismiss restore notice")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDailyChallengeBannerProvidesDailyChallengeAccessibilityLabels() {
        let banner = GameStatusBanner(
            kind: .dailyChallenge(dateIdentifier: "2026-12-22"),
            message: "Daily Challenge 2026-12-22"
        )
        let view = GameStatusBannerView(banner: banner, onDismiss: {})

        XCTAssertEqual(view.accessibilityLabel, "Daily challenge: Daily Challenge 2026-12-22")
        XCTAssertEqual(view.dismissButtonAccessibilityLabel, "Dismiss daily challenge")
    }
    #endif
}
