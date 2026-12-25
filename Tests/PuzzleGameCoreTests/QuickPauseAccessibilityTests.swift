import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class QuickPauseAccessibilityTests: XCTestCase {
    func testQuickPauseCardVisualAndVoiceOverStates() {
        let playing = QuickPauseOverlayCardView(
            snapshot: QuickPauseResumeSnapshot(isPaused: false, totalPausedSeconds: 15, pauseCount: 1)
        )
        XCTAssertEqual(playing.visualState, .playing)
        XCTAssertEqual(playing.accessibilitySummary, "Playing, pauses 1, 15 seconds total")
        XCTAssertEqual(playing.accessibilityHint, "Game is currently active")

        var resumed = false
        let paused = QuickPauseOverlayCardView(
            snapshot: QuickPauseResumeSnapshot(isPaused: true, reason: .userRequested, totalPausedSeconds: 45, pauseCount: 2),
            onResume: { resumed = true }
        )
        XCTAssertEqual(paused.visualState, .paused)
        XCTAssertTrue(paused.accessibilitySummary.contains("pauses 2"))
        XCTAssertEqual(paused.accessibilityHint, "Use Resume to continue the game")
        paused.onResume?()
        XCTAssertTrue(resumed)
    }

    func testQuickPauseErrorBannerAccessibilitySummary() {
        let banner = QuickPauseErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Pause state error: \(QuickPauseResumeError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore pause state")
    }
}
#endif
