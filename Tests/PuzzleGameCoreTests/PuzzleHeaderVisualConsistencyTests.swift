import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
final class PuzzleHeaderVisualConsistencyTests: XCTestCase {
    func testBestScoreProgressVisualsAcrossStates() {
        let noBest = PuzzleHeaderView(
            currentScore: 100,
            bestScore: 0,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(noBest.bestScorePercentageText, "0%")
        XCTAssertEqual(noBest.bestScoreProgressSystemImage, "flag.fill")
        XCTAssertEqual(noBest.bestScoreAccentColor, .accentColor)

        let climbing = PuzzleHeaderView(
            currentScore: 750,
            bestScore: 1000,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(climbing.bestScorePercentageText, "75%")
        XCTAssertEqual(climbing.bestScoreProgressSystemImage, "flag.fill")
        XCTAssertEqual(climbing.bestScoreAccentColor, .accentColor)

        let newBest = PuzzleHeaderView(
            currentScore: 1500,
            bestScore: 1000,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(newBest.bestScorePercentageText, "100%")
        XCTAssertEqual(newBest.bestScoreProgressSystemImage, "star.fill")
        XCTAssertEqual(newBest.bestScoreAccentColor, .orange)
    }

    func testUndoButtonColorsReflectEnabledState() {
        let disabledHeader = PuzzleHeaderView(
            currentScore: 0,
            bestScore: 500,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(disabledHeader.undoButtonBackgroundColor, Color.secondary.opacity(0.08))
        XCTAssertEqual(disabledHeader.undoButtonForegroundColor, .secondary)

        let enabledHeader = PuzzleHeaderView(
            currentScore: 100,
            bestScore: 500,
            canUndo: true,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(enabledHeader.undoButtonBackgroundColor, Color.secondary.opacity(0.16))
        XCTAssertEqual(enabledHeader.undoButtonForegroundColor, .primary)
    }
}
#endif
