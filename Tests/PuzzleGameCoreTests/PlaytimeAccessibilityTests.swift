import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PlaytimeAccessibilityTests: XCTestCase {
    func testPlaytimeSummaryCardStatesAndVoiceOver() {
        let normalSnapshot = PlaytimeSessionSnapshot(
            dayKey: "2026-12-26",
            todaySeconds: 600,
            sessionCount: 2,
            dailyLimitSeconds: 1800
        )
        let normalCard = PlaytimeSummaryCardView(snapshot: normalSnapshot)
        XCTAssertEqual(normalCard.visualState, .normal)
        XCTAssertEqual(normalCard.todayMinutesText, "10m")
        XCTAssertEqual(normalCard.statusText, "20m left")
        XCTAssertEqual(normalCard.accessibilitySummary, "Playtime today 10m across 2 sessions, 20m left")
        XCTAssertEqual(normalCard.accessibilityHint, "Tracks your daily play session duration")

        let limitSnapshot = PlaytimeSessionSnapshot(
            dayKey: "2026-12-26",
            todaySeconds: 1800,
            sessionCount: 3,
            dailyLimitSeconds: 1800
        )
        let limitCard = PlaytimeSummaryCardView(snapshot: limitSnapshot)
        XCTAssertEqual(limitCard.visualState, .limitReached)
        XCTAssertEqual(limitCard.statusText, "Break time")
        XCTAssertEqual(limitCard.accessibilitySummary, "Playtime today 30m across 3 sessions, Break time")
        XCTAssertEqual(limitCard.accessibilityHint, "Daily playtime limit reached. Consider taking a break")
    }

    func testPlaytimeErrorBannerAccessibilitySummary() {
        let banner = PlaytimeErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Playtime tracker error: \(PlaytimeSessionError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore playtime tracking")
    }
}
#endif
