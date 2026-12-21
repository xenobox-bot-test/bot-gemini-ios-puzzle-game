import XCTest
@testable import PuzzleGameCore

final class TilePresentationTests: XCTestCase {
    func testEmptyTileStyleHasEmptyDisplayTextAndFlag() {
        let style = TileStyle.forValue(0)

        XCTAssertTrue(style.isEmpty)
        XCTAssertEqual(style.value, 0)
        XCTAssertEqual(style.displayText, "")
        XCTAssertEqual(style.fontScale, .regular)
    }

    func testTileStyleAssignsFontScalesAcrossDigitRanges() {
        XCTAssertEqual(TileStyle.forValue(2).fontScale, .regular)
        XCTAssertEqual(TileStyle.forValue(64).fontScale, .regular)
        XCTAssertEqual(TileStyle.forValue(128).fontScale, .compact)
        XCTAssertEqual(TileStyle.forValue(512).fontScale, .compact)
        XCTAssertEqual(TileStyle.forValue(1024).fontScale, .condensed)
        XCTAssertEqual(TileStyle.forValue(2048).fontScale, .condensed)
        XCTAssertEqual(TileStyle.forValue(16384).fontScale, .micro)
    }

    func testTileStyleSwitchesForegroundContrastAfterFourAndUsesFallbackForHighValues() {
        let tileTwo = TileStyle.forValue(2)
        let tileFour = TileStyle.forValue(4)
        let tileEight = TileStyle.forValue(8)
        let tileHigh = TileStyle.forValue(4096)
        let tileHigher = TileStyle.forValue(8192)

        XCTAssertEqual(tileTwo.foreground, tileFour.foreground)
        XCTAssertNotEqual(tileFour.foreground, tileEight.foreground)
        XCTAssertNotEqual(tileTwo.background, tileEight.background)
        XCTAssertEqual(tileHigh.background, tileHigher.background)
        XCTAssertEqual(tileHigh.displayText, "4096")
        XCTAssertFalse(tileHigh.isEmpty)
    }

    func testOverlayStateMapsPlayingWonAndLostBoardsWithWinPrecedence() {
        let playingBoard = GameBoard(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 12)
        XCTAssertEqual(GameOverlayState.from(board: playingBoard), .hidden)

        let wonLockedBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2048]
        ], score: 20480)
        XCTAssertEqual(GameOverlayState.from(board: wonLockedBoard), .won(finalScore: 20480))

        let lostBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 340)
        XCTAssertEqual(GameOverlayState.from(board: lostBoard), .gameOver(finalScore: 340))
    }
}
