import XCTest
@testable import PuzzleGameCore

final class PuzzleHeaderOverlayAccessibilityHintsTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleHeaderViewAccessibilityHintsReflectUndoState() {
        let undoDisabled = PuzzleHeaderView(
            currentScore: 0,
            bestScore: 100,
            canUndo: false,
            selectedSize: .fourByFour,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(undoDisabled.undoButtonAccessibilityHint, "Make a move to enable undo")
        XCTAssertEqual(
            undoDisabled.resetButtonAccessibilityHint,
            "Starts a fresh game on the current board size"
        )
        XCTAssertEqual(
            undoDisabled.sizePickerAccessibilityHint,
            "Changes the board grid dimensions and starts a new game"
        )
        _ = undoDisabled.body

        let undoEnabled = PuzzleHeaderView(
            currentScore: 64,
            bestScore: 100,
            canUndo: true,
            selectedSize: .fiveByFive,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(undoEnabled.undoButtonAccessibilityHint, "Reverts the board to the previous move")
        _ = undoEnabled.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverlayViewRestartButtonAccessibilityHint() {
        let won = GameOverlayView(state: .won(finalScore: 2048), onRestart: {})
        let gameOver = GameOverlayView(state: .gameOver(finalScore: 512), onRestart: {})

        XCTAssertEqual(won.restartButtonAccessibilityHint, "Dismisses the overlay and starts a fresh game")
        XCTAssertEqual(gameOver.restartButtonAccessibilityHint, "Dismisses the overlay and starts a fresh game")
        _ = won.body
        _ = gameOver.body
    }
    #endif
}
