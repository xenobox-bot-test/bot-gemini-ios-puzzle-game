import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class OverlayAndScoreBadgeVisualTests: XCTestCase {
    func testGameOverlayStatusBadgeAndBorderAcrossStates() {
        let hidden = GameOverlayView(state: .hidden, onRestart: {})
        XCTAssertEqual(hidden.statusBadgeText, "")
        XCTAssertEqual(hidden.overlayBorderColor, Color.secondary.opacity(0.35))

        let won = GameOverlayView(state: .won(finalScore: 4096), onRestart: {})
        XCTAssertEqual(won.statusBadgeText, "Victory")
        XCTAssertEqual(won.overlayBorderColor, Color.orange.opacity(0.35))

        let gameOver = GameOverlayView(state: .gameOver(finalScore: 1024), onRestart: {})
        XCTAssertEqual(gameOver.statusBadgeText, "Game Over")
        XCTAssertEqual(gameOver.overlayBorderColor, Color.red.opacity(0.35))
    }

    func testScoreBadgeCornerRadiusAndAccessibilityHint() {
        let scoreBadge = ScoreBadgeView(title: "SCORE", value: 123456, isHighlighted: false)
        XCTAssertEqual(scoreBadge.badgeCornerRadius, 10)
        XCTAssertEqual(scoreBadge.badgeAccessibilityHint, "Current game score")

        let bestBadge = ScoreBadgeView(title: "BEST", value: 123456, isHighlighted: true)
        XCTAssertEqual(bestBadge.badgeCornerRadius, 10)
        XCTAssertEqual(bestBadge.badgeAccessibilityHint, "Current personal best score")
    }
}
#endif
