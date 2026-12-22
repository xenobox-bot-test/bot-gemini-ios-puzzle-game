import XCTest
@testable import PuzzleGameCore

final class HeaderOverlayAccessibilityHintsEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHeaderUndoHintTracksGameSessionMoveUndoAndReset() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var session = GameSession(board: board, bestScore: 0)
        var generator = SeededGenerator(seed: 1001)

        let initialHeader = PuzzleHeaderView(
            currentScore: session.currentScore,
            bestScore: session.bestScore,
            canUndo: session.canUndo,
            selectedSize: session.selectedSize,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(initialHeader.undoButtonAccessibilityHint, "Make a move to enable undo")
        _ = initialHeader.body

        let outcome = session.applyMove(.left, generator: &generator)
        XCTAssertTrue(outcome.moved)
        let afterMoveHeader = PuzzleHeaderView(
            currentScore: session.currentScore,
            bestScore: session.bestScore,
            canUndo: session.canUndo,
            selectedSize: session.selectedSize,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(afterMoveHeader.undoButtonAccessibilityHint, "Reverts the board to the previous move")
        _ = afterMoveHeader.body

        XCTAssertTrue(session.undo())
        let afterUndoHeader = PuzzleHeaderView(
            currentScore: session.currentScore,
            bestScore: session.bestScore,
            canUndo: session.canUndo,
            selectedSize: session.selectedSize,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(afterUndoHeader.undoButtonAccessibilityHint, "Make a move to enable undo")

        _ = session.applyMove(.right, generator: &generator)
        session.reset(generator: &generator)
        let afterResetHeader = PuzzleHeaderView(
            currentScore: session.currentScore,
            bestScore: session.bestScore,
            canUndo: session.canUndo,
            selectedSize: session.selectedSize,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(afterResetHeader.undoButtonAccessibilityHint, "Make a move to enable undo")
        _ = afterResetHeader.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testHeaderHintsRemainConsistentAcrossBoardSizeChanges() {
        var session = GameSession(board: GameBoard(size: 4), bestScore: 0)
        var generator = SeededGenerator(seed: 2026)

        for option in BoardSizeOption.allCases {
            session.changeBoardSize(option, generator: &generator)
            let header = PuzzleHeaderView(
                currentScore: session.currentScore,
                bestScore: session.bestScore,
                canUndo: session.canUndo,
                selectedSize: session.selectedSize,
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            XCTAssertFalse(session.canUndo)
            XCTAssertEqual(header.undoButtonAccessibilityHint, "Make a move to enable undo")
            XCTAssertEqual(header.sizePickerAccessibilityLabel, "Board size: \(option.label)")
            XCTAssertEqual(
                header.sizePickerAccessibilityHint,
                "Changes the board grid dimensions and starts a new game"
            )
            _ = header.body
        }
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverlayRestartHintIntegratesWithBoardStates() {
        let playingBoard = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 8
        )
        let wonBoard = GameBoard(
            cells: [
                [2048, 0, 0, 0],
                [0, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 4096
        )
        let lostBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 320
        )

        let hiddenOverlay = GameOverlayView(state: .from(board: playingBoard), onRestart: {})
        let wonOverlay = GameOverlayView(state: .from(board: wonBoard), onRestart: {})
        let lostOverlay = GameOverlayView(state: .from(board: lostBoard), onRestart: {})

        XCTAssertEqual(hiddenOverlay.restartButtonAccessibilityHint, "Dismisses the overlay and starts a fresh game")
        XCTAssertEqual(wonOverlay.restartButtonAccessibilityHint, "Dismisses the overlay and starts a fresh game")
        XCTAssertEqual(lostOverlay.restartButtonAccessibilityHint, "Dismisses the overlay and starts a fresh game")
        XCTAssertEqual(wonOverlay.accessibilityLabel, "You win, Score: 4096")
        XCTAssertEqual(lostOverlay.accessibilityLabel, "Game over, Score: 320")
        _ = hiddenOverlay.body
        _ = wonOverlay.body
        _ = lostOverlay.body
    }
    #endif
}
