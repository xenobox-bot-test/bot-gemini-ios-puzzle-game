import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class LoginStreakAccessibilityTests: XCTestCase {
    func testLoginStreakCardVisualAndVoiceOverStates() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let claimableCard = LoginStreakCardView(
            snapshot: LoginStreakRewardSnapshot(),
            referenceDate: now
        )
        XCTAssertEqual(claimableCard.visualState, .claimable)
        XCTAssertTrue(claimableCard.accessibilitySummary.contains("ready to claim"))
        XCTAssertEqual(claimableCard.accessibilityHint, "Use Claim to collect today's streak reward")

        var claimedSnapshot = LoginStreakRewardSnapshot()
        _ = claimedSnapshot.claim(on: now)
        let claimedCard = LoginStreakCardView(
            snapshot: claimedSnapshot,
            referenceDate: now
        )
        XCTAssertEqual(claimedCard.visualState, .claimed)
        XCTAssertTrue(claimedCard.accessibilitySummary.contains("already claimed today"))
        XCTAssertEqual(claimedCard.accessibilityHint, "Return tomorrow to continue your streak")
    }

    func testLoginStreakErrorBannerAccessibilitySummary() {
        let banner = LoginStreakErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Login streak error: \(LoginStreakRewardError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore login streak rewards")
    }
}
#endif
