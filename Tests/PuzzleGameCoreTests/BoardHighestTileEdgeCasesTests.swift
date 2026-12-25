import XCTest
@testable import PuzzleGameCore

final class BoardHighestTileEdgeCasesTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleBoardViewOutOfBoundsIndicesReturnFalse() {
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [0, 32, 64, 0],
            [0, 0, 128, 0],
            [0, 0, 0, 256]
        ])
        let view = PuzzleBoardView(board: board, onRestart: {})

        XCTAssertEqual(view.highestTileValue, 256)
        XCTAssertTrue(view.isHighestTile(row: 3, column: 3))
        XCTAssertFalse(view.isHighestTile(row: -1, column: 3))
        XCTAssertFalse(view.isHighestTile(row: 3, column: -1))
        XCTAssertFalse(view.isHighestTile(row: 4, column: 0))
        XCTAssertFalse(view.isHighestTile(row: 0, column: 4))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleBoardViewClampsNegativeOnlyBoardHighestTileToZero() {
        let board = GameBoard(cells: [
            [-4, -2],
            [-8, -16]
        ])
        let view = PuzzleBoardView(board: board, onRestart: {})

        XCTAssertEqual(view.highestTileValue, 0)
        XCTAssertFalse(view.isHighestTile(row: 0, column: 0))
        XCTAssertFalse(view.isHighestTile(row: 1, column: 1))
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewNegativeValueIgnoresHighestHighlight() {
        let cell = TileCellView(value: -16, isHighestTile: true)

        XCTAssertFalse(cell.isHighestTile)
        XCTAssertFalse(cell.isMilestoneTile)
        XCTAssertFalse(cell.isHighlighted)
        XCTAssertEqual(cell.borderWidth, 0)
        XCTAssertEqual(cell.accessibilityValue, "")
    }
    #endif
}
