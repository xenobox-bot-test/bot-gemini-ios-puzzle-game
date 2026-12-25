import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class HintQuotaAccessibilityTests: XCTestCase {
    func testHintQuotaBadgeVisualAndVoiceOverStates() {
        let full = HintQuotaBadgeView(snapshot: HintQuotaSnapshot(availableHints: 3, maxHints: 3))
        XCTAssertEqual(full.visualState, .full)
        XCTAssertEqual(full.accessibilityHint, "Hint quota is full")

        let recharging = HintQuotaBadgeView(
            snapshot: HintQuotaSnapshot(availableHints: 1, maxHints: 3),
            countdownSeconds: 95
        )
        XCTAssertEqual(recharging.visualState, .recharging)
        XCTAssertEqual(recharging.formattedCountdown, "1:35")
        XCTAssertEqual(recharging.accessibilityHint, "Hints are recharging over time")

        let exhausted = HintQuotaBadgeView(
            snapshot: HintQuotaSnapshot(availableHints: 0, maxHints: 3),
            countdownSeconds: 120
        )
        XCTAssertEqual(exhausted.visualState, .exhausted)
        XCTAssertEqual(exhausted.accessibilityHint, "Wait for hints to recharge before requesting another suggestion")
    }

    func testHintQuotaErrorBannerAccessibilitySummary() {
        let banner = HintQuotaErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Hint quota error: \(HintQuotaError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore hint quota")
    }
}
#endif
