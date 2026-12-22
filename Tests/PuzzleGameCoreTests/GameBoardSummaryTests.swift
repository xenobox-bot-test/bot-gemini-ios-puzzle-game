import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryTests: XCTestCase {
    func testSummaryForEmptyBoard() {
        let board = GameBoard(size: 4)
        let summary = GameBoardSummary.from(board: board)

        XCTAssertEqual(summary.size, 4)
        XCTAssertEqual(summary.totalCells, 16)
        XCTAssertEqual(summary.occupiedCells, 0)
        XCTAssertEqual(summary.emptyCells, 16)
        XCTAssertEqual(summary.fillRatio, 0.0, accuracy: 0.0001)
        XCTAssertEqual(summary.highestTile, 0)
        XCTAssertEqual(summary.score, 0)
        XCTAssertEqual(summary.status, .playing)
        XCTAssertFalse(summary.hasMergeableMove)
    }

    func testSummaryDetectsHorizontalAndVerticalMergeablePairs() {
        let horizontal = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let hSummary = GameBoardSummary.from(board: horizontal)
        XCTAssertEqual(hSummary.occupiedCells, 3)
        XCTAssertEqual(hSummary.emptyCells, 13)
        XCTAssertEqual(hSummary.fillRatio, 3.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(hSummary.highestTile, 4)
        XCTAssertEqual(hSummary.score, 12)
        XCTAssertTrue(hSummary.hasMergeableMove)

        let vertical = GameBoard(
            cells: [
                [8, 0, 0, 0],
                [8, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 24
        )
        let vSummary = GameBoardSummary.from(board: vertical)
        XCTAssertEqual(vSummary.occupiedCells, 2)
        XCTAssertEqual(vSummary.emptyCells, 14)
        XCTAssertEqual(vSummary.highestTile, 8)
        XCTAssertTrue(vSummary.hasMergeableMove)
    }

    func testSummaryForLostAndWonBoards() {
        let lostBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 320
        )
        let lostSummary = GameBoardSummary.from(board: lostBoard)
        XCTAssertEqual(lostSummary.occupiedCells, 16)
        XCTAssertEqual(lostSummary.emptyCells, 0)
        XCTAssertEqual(lostSummary.fillRatio, 1.0, accuracy: 0.0001)
        XCTAssertEqual(lostSummary.highestTile, 4)
        XCTAssertEqual(lostSummary.status, .lost)
        XCTAssertFalse(lostSummary.hasMergeableMove)

        let wonBoard = GameBoard(
            cells: [
                [2048, 0, 0, 0],
                [0, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 4096
        )
        let wonSummary = GameBoardSummary.from(board: wonBoard)
        XCTAssertEqual(wonSummary.occupiedCells, 2)
        XCTAssertEqual(wonSummary.highestTile, 2048)
        XCTAssertEqual(wonSummary.status, .won)
        XCTAssertFalse(wonSummary.hasMergeableMove)
    }
}
