import XCTest
@testable import PuzzleGameCore

final class BoardThemeWiringTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewUsesProvidedPaletteStyle() {
        for theme in PuzzleTheme.allCases {
            let palette = PuzzleThemePalette.forTheme(theme)
            let cell = TileCellView(value: 16, palette: palette)
            XCTAssertEqual(cell.style, palette.tileStyle(for: 16))
        }
        let defaultCell = TileCellView(value: 4)
        XCTAssertEqual(defaultCell.style, PuzzleThemePalette.forTheme(.classic).tileStyle(for: 4))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testBoardAndRootViewsDefaultToClassicAndAcceptCustomPalette() {
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let defaultBoardView = PuzzleBoardView(board: board, onRestart: {})
        XCTAssertEqual(defaultBoardView.palette, .forTheme(.classic))

        let darkPalette = PuzzleThemePalette.forTheme(.dark)
        let darkBoardView = PuzzleBoardView(board: board, palette: darkPalette, onRestart: {})
        XCTAssertEqual(darkBoardView.palette, darkPalette)

        let state = PuzzleRootState.from(session: GameSession(board: board))
        let defaultRoot = PuzzleRootView(state: state, onUndo: {}, onReset: {}, onSelectSize: { _ in })
        XCTAssertEqual(defaultRoot.palette, .forTheme(.classic))

        let highContrast = PuzzleThemePalette.forTheme(.highContrast)
        let themedRoot = PuzzleRootView(state: state, palette: highContrast, onUndo: {}, onReset: {}, onSelectSize: { _ in })
        XCTAssertEqual(themedRoot.palette, highContrast)
    }
    #endif
}
