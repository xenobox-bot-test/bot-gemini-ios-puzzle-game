import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryOccupancyFlagsEdgeCasesTests: XCTestCase {
    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptySummary = GameBoardSummary.from(board: GameBoard(cells: emptyCells, score: 0))
            XCTAssertTrue(emptySummary.isEmpty)
            XCTAssertFalse(emptySummary.isFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleSummary = GameBoardSummary.from(board: GameBoard(cells: singleCells, score: 0))
            XCTAssertFalse(singleSummary.isEmpty)
            XCTAssertFalse(singleSummary.isFull)
            XCTAssertEqual(singleSummary.occupiedCells, 1)
            XCTAssertEqual(singleSummary.emptyCells, n * n - 1)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullSummary = GameBoardSummary.from(board: GameBoard(cells: fullCells, score: 0))
            XCTAssertFalse(fullSummary.isEmpty)
            XCTAssertTrue(fullSummary.isFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let summary = GameBoardSummary.from(board: GameBoard(cells: cells, score: 100))

        XCTAssertFalse(summary.isEmpty)
        XCTAssertFalse(summary.isFull)
        XCTAssertEqual(summary.emptyCells, 1)
        XCTAssertEqual(summary.occupiedCells, 15)
    }

    func testDirectInitializerNegativeEmptyCellsClampsToZeroForBothFlags() {
        let summary = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 16,
            emptyCells: -3,
            fillRatio: 1.0,
            highestTile: 16,
            score: 32,
            status: .playing,
            hasMergeableMove: false
        )

        XCTAssertEqual(summary.occupiedCells, 0)
        XCTAssertEqual(summary.emptyCells, 0)
        XCTAssertTrue(summary.isEmpty)
        XCTAssertTrue(summary.isFull)
    }
}
