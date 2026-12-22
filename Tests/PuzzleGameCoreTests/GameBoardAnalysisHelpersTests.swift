import XCTest
@testable import PuzzleGameCore

final class GameBoardAnalysisHelpersTests: XCTestCase {
    func testTileValueDistributionCountsOnlyPositiveTiles() {
        let empty = GameBoard(size: 4)
        XCTAssertEqual(empty.tileValueDistribution(), [:])

        let board = GameBoard(
            cells: [
                [2, 2, 4, 0],
                [4, 8, 0, 0],
                [2, 0, 16, 0],
                [0, 0, 0, 0]
            ],
            score: 40
        )
        XCTAssertEqual(
            board.tileValueDistribution(),
            [2: 3, 4: 2, 8: 1, 16: 1]
        )
    }

    func testAvailableMoveDirectionsForEmptyLockedAndPartialBoards() {
        let empty = GameBoard(size: 4)
        XCTAssertEqual(empty.availableMoveDirections(), [])

        let locked = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 320
        )
        XCTAssertEqual(locked.availableMoveDirections(), [])

        let onlyRightAndDown = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        XCTAssertEqual(onlyRightAndDown.availableMoveDirections(), [.down, .right])
    }

    func testAvailableMoveDirectionsDoesNotMutateOriginalBoard() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let directions = board.availableMoveDirections()
        XCTAssertEqual(directions, [.down, .left, .right])
        XCTAssertEqual(board.score, 12)
        XCTAssertEqual(board.cells[0], [2, 2, 0, 0])
    }
}
