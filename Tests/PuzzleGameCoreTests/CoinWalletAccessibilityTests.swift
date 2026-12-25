import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class CoinWalletAccessibilityTests: XCTestCase {
    func testCoinWalletBadgeVisualAndVoiceOverStates() {
        let empty = CoinWalletBadgeView(snapshot: CoinWalletSnapshot(balance: 0))
        XCTAssertEqual(empty.visualState, .empty)
        XCTAssertEqual(empty.accessibilityLabel, "0 coins available")
        XCTAssertEqual(empty.accessibilityHint, "Earn coins by completing games or daily rewards")

        let funded = CoinWalletBadgeView(snapshot: CoinWalletSnapshot(balance: 1250))
        XCTAssertEqual(funded.visualState, .funded)
        XCTAssertEqual(funded.accessibilityLabel, "1,250 coins available")
        XCTAssertEqual(funded.accessibilityHint, "Coins can be spent on hints and board skins")
    }

    func testCoinWalletErrorBannerAccessibilitySummary() {
        let banner = CoinWalletErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Coin wallet error: \(CoinWalletError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore coin wallet")
    }
}
#endif
