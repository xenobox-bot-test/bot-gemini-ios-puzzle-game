import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryOccupancyFlagsTests: XCTestCase {
    func testEmptyBoardReportsIsEmptyTrueAndIsFullFalse() {
        let board = GameBoard(
            cells: [
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let summary = GameBoardSummary.from(board: board)

        XCTAssertTrue(summary.isEmpty)
        XCTAssertFalse(summary.isFull)
        XCTAssertEqual(summary.fillPercentage, 0)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let board = GameBoard(
            cells: [
                [2, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 8
        )
        let summary = GameBoardSummary.from(board: board)

        XCTAssertFalse(summary.isEmpty)
        XCTAssertFalse(summary.isFull)
        XCTAssertEqual(summary.occupiedCells, 2)
        XCTAssertEqual(summary.emptyCells, 14)
    }

    func testFullBoardReportsIsEmptyFalseAndIsFullTrue() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let summary = GameBoardSummary.from(board: board)

        XCTAssertFalse(summary.isEmpty)
        XCTAssertTrue(summary.isFull)
        XCTAssertEqual(summary.fillPercentage, 100)
    }
}
