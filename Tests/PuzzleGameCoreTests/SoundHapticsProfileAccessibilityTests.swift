import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class SoundHapticsProfileAccessibilityTests: XCTestCase {
    func testProfileCardVisualAndVoiceOverStates() {
        var activeSnapshot = SoundAndHapticsProfileSnapshot()
        activeSnapshot.applyPreset(.classic)
        let activeCard = SoundAndHapticsProfileCardView(snapshot: activeSnapshot)
        XCTAssertEqual(activeCard.visualState, .active)
        XCTAssertTrue(activeCard.accessibilitySummary.contains(activeSnapshot.preset.displayName))
        XCTAssertEqual(activeCard.accessibilityHint, "Choose a feedback preset or Mute to silence audio")

        var mutedSnapshot = activeSnapshot
        mutedSnapshot.setMasterMuted(true)
        let mutedCard = SoundAndHapticsProfileCardView(snapshot: mutedSnapshot)
        XCTAssertEqual(mutedCard.visualState, .muted)
        XCTAssertEqual(mutedCard.statusSummary, "Muted")
        XCTAssertTrue(mutedCard.accessibilitySummary.contains("Muted"))
        XCTAssertEqual(mutedCard.accessibilityHint, "Use Unmute to restore audio and haptic feedback")
    }

    func testProfileErrorBannerAccessibilitySummary() {
        let banner = SoundAndHapticsProfileErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Sound and haptics profile error: \(SoundAndHapticsProfileError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore default sound and haptics profile")
    }
}
#endif
