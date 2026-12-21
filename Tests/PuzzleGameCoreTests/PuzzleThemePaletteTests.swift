import XCTest
@testable import PuzzleGameCore

final class PuzzleThemePaletteTests: XCTestCase {
    func testAllThemesProvideDistinctBoardAndEmptyTileColors() {
        let palettes = PuzzleTheme.allCases.map(PuzzleThemePalette.forTheme)
        XCTAssertEqual(Set(palettes.map { "\($0.boardBackground.red)-\($0.boardBackground.green)-\($0.boardBackground.blue)" }).count, 3)
        XCTAssertEqual(Set(palettes.map { "\($0.emptyTileBackground.red)-\($0.emptyTileBackground.green)-\($0.emptyTileBackground.blue)" }).count, 3)
    }

    func testClassicPaletteMatchesDefaultTileStyleForStandardValues() {
        let palette = PuzzleThemePalette.forTheme(.classic)
        for value in [0, 2, 4, 8, 64, 1024, 2048] {
            XCTAssertEqual(palette.tileStyle(for: value), TileStyle.forValue(value))
        }
    }

    func testHighContrastPaletteProducesExpectedEmptyAndActiveColors() {
        let palette = PuzzleThemePalette.forTheme(.highContrast)
        let empty = palette.tileStyle(for: 0)
        XCTAssertTrue(empty.isEmpty)
        XCTAssertEqual(empty.background, palette.emptyTileBackground)

        let tileTwo = palette.tileStyle(for: 2)
        XCTAssertEqual(tileTwo.displayText, "2")
        XCTAssertEqual(tileTwo.foreground, palette.secondaryText)

        let tileEight = palette.tileStyle(for: 8)
        XCTAssertEqual(tileEight.displayText, "8")
        XCTAssertEqual(tileEight.foreground, palette.primaryText)
    }

    func testDarkPalettePreservesDisplayTextAndFontScaleProgression() {
        let palette = PuzzleThemePalette.forTheme(.dark)
        XCTAssertEqual(palette.tileStyle(for: 2).fontScale, .regular)
        XCTAssertEqual(palette.tileStyle(for: 128).fontScale, .compact)
        XCTAssertEqual(palette.tileStyle(for: 2048).fontScale, .condensed)
        XCTAssertEqual(palette.tileStyle(for: 16_384).fontScale, .micro)
        XCTAssertEqual(palette.tileStyle(for: 2048).displayText, "2048")
        XCTAssertEqual(palette.tileStyle(for: 2048).foreground, palette.primaryText)
    }
}
