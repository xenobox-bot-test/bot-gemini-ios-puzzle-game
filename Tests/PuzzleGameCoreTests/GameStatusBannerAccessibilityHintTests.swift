import XCTest
@testable import PuzzleGameCore

final class GameStatusBannerAccessibilityHintTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDismissButtonAccessibilityHintMatchesBannerKind() {
        let saveErrorBanner = GameStatusBanner(kind: .saveError, message: "Save failed")
        let restoreBanner = GameStatusBanner(kind: .restoreFallback, message: "Restored defaults")
        let dailyBanner = GameStatusBanner(
            kind: .dailyChallenge(dateIdentifier: "2026-12-23"),
            message: "Daily puzzle active"
        )

        let saveErrorView = GameStatusBannerView(banner: saveErrorBanner, onDismiss: {})
        let restoreView = GameStatusBannerView(banner: restoreBanner, onDismiss: {})
        let dailyView = GameStatusBannerView(banner: dailyBanner, onDismiss: {})

        XCTAssertEqual(saveErrorView.dismissButtonAccessibilityHint, "Hides the save error banner")
        XCTAssertEqual(restoreView.dismissButtonAccessibilityHint, "Hides the restore notice banner")
        XCTAssertEqual(dailyView.dismissButtonAccessibilityHint, "Hides the daily challenge banner")
        _ = saveErrorView.body
        _ = restoreView.body
        _ = dailyView.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDismissButtonHintPreservedOnNonDismissibleBanner() {
        let banner = GameStatusBanner(kind: .saveError, message: "Disk full", isDismissible: false)
        let view = GameStatusBannerView(banner: banner, onDismiss: {})

        XCTAssertEqual(view.dismissButtonAccessibilityHint, "Hides the save error banner")
        _ = view.body
    }
    #endif
}
