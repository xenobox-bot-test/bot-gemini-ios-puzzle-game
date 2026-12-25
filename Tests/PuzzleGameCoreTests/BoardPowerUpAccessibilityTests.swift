import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class BoardPowerUpAccessibilityTests: XCTestCase {
    func testPowerUpBarVisualAndVoiceOverStates() {
        let available = BoardPowerUpBarView(
            snapshot: BoardPowerUpInventorySnapshot(shuffle: 2, removeLowestTile: 1, extraUndo: 0),
            onSelectPowerUp: { _ in }
        )
        XCTAssertEqual(available.visualState, .available)
        XCTAssertEqual(available.accessibilitySummary, "Power-ups: 3 remaining")
        XCTAssertEqual(available.accessibilityHint, "Select a power-up to help with the current board")

        let exhausted = BoardPowerUpBarView(
            snapshot: BoardPowerUpInventorySnapshot(shuffle: 0, removeLowestTile: 0, extraUndo: 0),
            onSelectPowerUp: { _ in }
        )
        XCTAssertEqual(exhausted.visualState, .exhausted)
        XCTAssertEqual(exhausted.accessibilitySummary, "Power-ups: none remaining")
        XCTAssertEqual(exhausted.accessibilityHint, "Earn or reset power-ups to use them again")

        let disabled = BoardPowerUpBarView(
            snapshot: BoardPowerUpInventorySnapshot(shuffle: 2, removeLowestTile: 2, extraUndo: 2),
            isBoardFinished: true,
            onSelectPowerUp: { _ in }
        )
        XCTAssertEqual(disabled.visualState, .disabled)
        XCTAssertEqual(disabled.accessibilitySummary, "Power-ups unavailable while game is finished")
        XCTAssertEqual(disabled.accessibilityHint, "Start a new game to use power-ups")
    }

    func testPowerUpErrorBannerAccessibilitySummaryAndHint() {
        let recoverable = BoardPowerUpErrorBannerView(message: "Storage corrupted", onReset: {})
        XCTAssertEqual(recoverable.accessibilitySummary, "Power-up error: Storage corrupted")
        XCTAssertEqual(recoverable.accessibilityHint, "Reset to restore saved power-ups")

        let usageOnly = BoardPowerUpErrorBannerView(message: "No eligible tile")
        XCTAssertEqual(usageOnly.accessibilitySummary, "Power-up error: No eligible tile")
        XCTAssertEqual(usageOnly.accessibilityHint, "Dismiss or adjust the board to continue")
    }
}
#endif
