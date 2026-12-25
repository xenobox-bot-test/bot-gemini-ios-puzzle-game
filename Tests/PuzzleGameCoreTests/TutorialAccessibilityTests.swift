import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class TutorialAccessibilityTests: XCTestCase {
    func testTutorialCardVisualAndVoiceOverStates() {
        let initial = TutorialProgressCardView(snapshot: TutorialOnboardingSnapshot())
        XCTAssertEqual(initial.visualState, .inProgress)
        XCTAssertTrue(initial.accessibilitySummary.contains("next step:"))
        XCTAssertEqual(initial.accessibilityHint, "Complete the next step or use Skip to dismiss onboarding")

        var skippedSnapshot = TutorialOnboardingSnapshot()
        skippedSnapshot.skipAll()
        let skipped = TutorialProgressCardView(snapshot: skippedSnapshot)
        XCTAssertEqual(skipped.visualState, .skipped)
        XCTAssertEqual(skipped.accessibilitySummary, "Getting started tutorial skipped")
        XCTAssertEqual(skipped.accessibilityHint, "Onboarding was skipped")

        var completedSnapshot = TutorialOnboardingSnapshot()
        for step in TutorialOnboardingStep.allCases {
            _ = completedSnapshot.complete(step)
        }
        let completed = TutorialProgressCardView(snapshot: completedSnapshot)
        XCTAssertEqual(completed.visualState, .completed)
        XCTAssertTrue(completed.accessibilitySummary.contains("completed"))
        XCTAssertEqual(completed.accessibilityHint, "All onboarding steps are complete")
    }

    func testTutorialErrorBannerAccessibilitySummary() {
        let banner = TutorialOnboardingErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Tutorial onboarding error: \(TutorialOnboardingError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Restart to reset tutorial onboarding progress")
    }
}
#endif
