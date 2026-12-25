import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class MoveUndoQuotaAccessibilityTests: XCTestCase {
    func testUndoQuotaBadgeVisualAndVoiceOverStates() {
        let normal = MoveUndoQuotaBadgeView(snapshot: MoveUndoQuotaSnapshot(remainingCharges: 3, maxCharges: 3))
        XCTAssertEqual(normal.visualState, .normal)
        XCTAssertEqual(normal.accessibilityHint, "Undo charges available for this game")

        let low = MoveUndoQuotaBadgeView(snapshot: MoveUndoQuotaSnapshot(remainingCharges: 1, maxCharges: 3))
        XCTAssertEqual(low.visualState, .low)
        XCTAssertEqual(low.accessibilityHint, "Last undo charge remaining")

        let exhausted = MoveUndoQuotaBadgeView(snapshot: MoveUndoQuotaSnapshot(remainingCharges: 0, maxCharges: 3))
        XCTAssertEqual(exhausted.visualState, .exhausted)
        XCTAssertEqual(exhausted.accessibilityHint, "Start a new game to refill undo charges")
    }

    func testUndoQuotaErrorBannerAccessibilitySummary() {
        let banner = MoveUndoQuotaErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Undo quota error: \(MoveUndoQuotaError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore undo quota")
    }
}
#endif
