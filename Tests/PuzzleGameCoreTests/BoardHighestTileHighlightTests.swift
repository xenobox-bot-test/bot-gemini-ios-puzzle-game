import XCTest
@testable import PuzzleGameCore

final class BoardHighestTileHighlightTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testTileCellViewHighlightsHighestAndMilestoneStates() {
        let empty = TileCellView(value: 0, isHighestTile: true)
        XCTAssertFalse(empty.isHighestTile)
        XCTAssertFalse(empty.isMilestoneTile)
        XCTAssertFalse(empty.isHighlighted)
        XCTAssertEqual(empty.borderWidth, 0)
        XCTAssertEqual(empty.accessibilityValue, "")

        let regular = TileCellView(value: 16, isHighestTile: false)
        XCTAssertFalse(regular.isHighlighted)
        XCTAssertEqual(regular.borderWidth, 0)
        XCTAssertEqual(regular.accessibilityValue, "")

        let highest = TileCellView(value: 512, isHighestTile: true)
        XCTAssertTrue(highest.isHighestTile)
        XCTAssertFalse(highest.isMilestoneTile)
        XCTAssertTrue(highest.isHighlighted)
        XCTAssertEqual(highest.borderWidth, 2)
        XCTAssertEqual(highest.accessibilityValue, "Highest tile")

        let milestone = TileCellView(value: 2048, isHighestTile: false)
        XCTAssertTrue(milestone.isMilestoneTile)
        XCTAssertTrue(milestone.isHighlighted)
        XCTAssertEqual(milestone.borderWidth, 3)
        XCTAssertEqual(milestone.accessibilityValue, "Milestone tile")

        let highestMilestone = TileCellView(value: 4096, isHighestTile: true)
        XCTAssertTrue(highestMilestone.isHighestTile)
        XCTAssertTrue(highestMilestone.isMilestoneTile)
        XCTAssertEqual(highestMilestone.borderWidth, 3)
        XCTAssertEqual(highestMilestone.accessibilityValue, "Highest milestone tile")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testPuzzleBoardViewIdentifiesHighestTileCells() {
        let emptyBoard = GameBoard(cells: Array(repeating: Array(repeating: 0, count: 4), count: 4))
        let emptyView = PuzzleBoardView(board: emptyBoard, onRestart: {})
        XCTAssertEqual(emptyView.highestTileValue, 0)
        XCTAssertFalse(emptyView.isHighestTile(row: 0, column: 0))

        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 512, 512],
            [0, 0, 0, 4]
        ])
        let view = PuzzleBoardView(board: board, onRestart: {})
        XCTAssertEqual(view.highestTileValue, 512)
        XCTAssertTrue(view.isHighestTile(row: 2, column: 2))
        XCTAssertTrue(view.isHighestTile(row: 2, column: 3))
        XCTAssertFalse(view.isHighestTile(row: 1, column: 3))
        XCTAssertFalse(view.isHighestTile(row: 2, column: 0))
    }
    #endif
}
