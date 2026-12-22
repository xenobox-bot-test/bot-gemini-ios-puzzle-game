import XCTest
@testable import PuzzleGameCore

final class BoardAndHeaderAccessibilityEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewAccessibilityClampsNegativeAndFormatsHighValuesAcrossThemes() {
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let negativeTile = TileCellView(value: -8, palette: palette)
            let zeroTile = TileCellView(value: 0, palette: palette)
            let highTile = TileCellView(value: 8192, palette: palette)

            XCTAssertEqual(negativeTile.accessibilityLabel, "Empty tile")
            XCTAssertEqual(zeroTile.accessibilityLabel, "Empty tile")
            XCTAssertEqual(highTile.accessibilityLabel, "Tile 8192")
            _ = negativeTile.body
            _ = highTile.body
        }
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverlayAndBoardViewAccessibilityIntegrateWithBoardStatus() {
        let playingBoard = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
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

        let playingOverlay = GameOverlayView(state: .from(board: playingBoard), onRestart: {})
        let wonOverlay = GameOverlayView(state: .from(board: wonBoard), onRestart: {})
        let lostOverlay = GameOverlayView(state: .from(board: lostBoard), onRestart: {})

        XCTAssertEqual(playingOverlay.accessibilityLabel, "")
        XCTAssertEqual(wonOverlay.accessibilityLabel, "You win, Score: 4096")
        XCTAssertEqual(lostOverlay.accessibilityLabel, "Game over, Score: 320")

        let wonBoardView = PuzzleBoardView(board: wonBoard, palette: .forTheme(.highContrast), onRestart: {})
        let lostBoardView = PuzzleBoardView(board: lostBoard, palette: .forTheme(.dark), onRestart: {})
        XCTAssertEqual(wonBoardView.accessibilityLabel, "Game board, 4 by 4")
        XCTAssertEqual(lostBoardView.accessibilityLabel, "Game board, 4 by 4")
        _ = wonBoardView.body
        _ = lostBoardView.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleHeaderAndScoreBadgeEdgeCaseAccessibilityLabels() {
        let highScoreBadge = ScoreBadgeView(title: "BEST", value: 999_999)
        XCTAssertEqual(highScoreBadge.accessibilityLabel, "BEST: 999999")
        _ = highScoreBadge.body

        for option in BoardSizeOption.allCases {
            let undoOff = PuzzleHeaderView(
                currentScore: 1024,
                bestScore: 999_999,
                canUndo: false,
                selectedSize: option,
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            let undoOn = PuzzleHeaderView(
                currentScore: 1024,
                bestScore: 999_999,
                canUndo: true,
                selectedSize: option,
                onUndo: {},
                onReset: {},
                onSelectSize: { _ in }
            )
            XCTAssertEqual(undoOff.undoButtonAccessibilityLabel, "Undo unavailable")
            XCTAssertEqual(undoOn.undoButtonAccessibilityLabel, "Undo last move")
            XCTAssertEqual(
                undoOn.headerAccessibilitySummary,
                "Score: 1024, Best: 999999, Board size: \(option.label)"
            )
            _ = undoOff.body
            _ = undoOn.body
        }
    }
    #endif
}
