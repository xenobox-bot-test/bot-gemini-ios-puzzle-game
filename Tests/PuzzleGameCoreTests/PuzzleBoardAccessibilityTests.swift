import XCTest
@testable import PuzzleGameCore

final class PuzzleBoardAccessibilityTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewAccessibilityLabelForEmptyAndFilledTiles() {
        let emptyTile = TileCellView(value: 0)
        let smallTile = TileCellView(value: 2)
        let largeTile = TileCellView(value: 2048, palette: .forTheme(.dark))

        XCTAssertEqual(emptyTile.accessibilityLabel, "Empty tile")
        XCTAssertEqual(smallTile.accessibilityLabel, "Tile 2")
        XCTAssertEqual(largeTile.accessibilityLabel, "Tile 2048")
        _ = emptyTile.body
        _ = smallTile.body
        _ = largeTile.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverlayViewAccessibilityLabels() {
        let hidden = GameOverlayView(state: .hidden, onRestart: {})
        let won = GameOverlayView(state: .won(finalScore: 2048), onRestart: {})
        let gameOver = GameOverlayView(state: .gameOver(finalScore: 512), onRestart: {})

        XCTAssertEqual(hidden.accessibilityLabel, "")
        XCTAssertEqual(won.accessibilityLabel, "You win, Score: 2048")
        XCTAssertEqual(gameOver.accessibilityLabel, "Game over, Score: 512")
        XCTAssertEqual(won.restartButtonAccessibilityLabel, "Start new game")
        XCTAssertEqual(gameOver.restartButtonAccessibilityLabel, "Start new game")
        _ = hidden.body
        _ = won.body
        _ = gameOver.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleBoardViewAccessibilityLabelMatchesBoardSize() {
        for option in BoardSizeOption.allCases {
            let board = GameBoard(size: option.rawValue)
            let boardView = PuzzleBoardView(board: board, onRestart: {})
            XCTAssertEqual(
                boardView.accessibilityLabel,
                "Game board, \(option.rawValue) by \(option.rawValue)"
            )
            _ = boardView.body
        }
    }
    @available(macOS 11.0, iOS 14.0, *)
    func testGameOverlayViewStatusIconsAndFormattedScore() {
        let hidden = GameOverlayView(state: .hidden, onRestart: {})
        let won = GameOverlayView(state: .won(finalScore: 123456), onRestart: {})
        let gameOver = GameOverlayView(state: .gameOver(finalScore: -20), onRestart: {})

        XCTAssertEqual(hidden.statusSystemImage, "")
        XCTAssertEqual(hidden.formattedScoreText, "")
        XCTAssertEqual(won.statusSystemImage, "trophy.fill")
        XCTAssertEqual(won.formattedScoreText, "Score: 123,456")
        XCTAssertEqual(gameOver.statusSystemImage, "xmark.octagon.fill")
        XCTAssertEqual(gameOver.formattedScoreText, "Score: 0")
    }
    #endif
}
