import XCTest
@testable import PuzzleGameCore

final class GameBoardAnalysisHelpersEdgeCasesTests: XCTestCase {
    func testTileValueDistributionOnThreeByThreeAndFiveByFiveBoards() {
        let board3 = GameBoard(
            cells: [
                [2, 4, 2],
                [8, 0, 4],
                [0, 2, 16]
            ],
            score: 48
        )
        let dist3 = board3.tileValueDistribution()
        XCTAssertEqual(dist3, [2: 3, 4: 2, 8: 1, 16: 1])
        XCTAssertEqual(dist3.values.reduce(0, +), GameBoardSummary.from(board: board3).occupiedCells)

        let board5 = GameBoard(size: 5)
        XCTAssertEqual(board5.tileValueDistribution(), [:])
        XCTAssertEqual(board5.availableMoveDirections(), [])
    }

    func testAvailableMoveDirectionsForCornerEmptyCells() {
        let topLeftEmpty = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 200
        )
        XCTAssertEqual(topLeftEmpty.availableMoveDirections(), [.up, .left])

        let bottomRightEmpty = GameBoard(
            cells: [
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64],
                [16, 32, 64, 0]
            ],
            score: 400
        )
        XCTAssertEqual(bottomRightEmpty.availableMoveDirections(), [.down, .right])
    }

    func testAvailableMoveDirectionsForMergeOnlyFullBoards() {
        let horizontalMergeOnly = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 8, 8]
            ],
            score: 120
        )
        XCTAssertEqual(horizontalMergeOnly.availableMoveDirections(), [.left, .right])

        let verticalMergeOnly = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 8],
                [4, 2, 4, 8]
            ],
            score: 120
        )
        XCTAssertEqual(verticalMergeOnly.availableMoveDirections(), [.up, .down])
    }
}
