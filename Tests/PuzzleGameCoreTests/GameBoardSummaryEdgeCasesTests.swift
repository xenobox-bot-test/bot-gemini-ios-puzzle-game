import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryEdgeCasesTests: XCTestCase {
    func testSummaryForThreeByThreeAndFiveByFiveBoards() {
        let threeByThree = GameBoard(
            cells: [
                [2, 4, 8],
                [16, 32, 64],
                [0, 0, 128]
            ],
            score: 512
        )
        let smallSummary = GameBoardSummary.from(board: threeByThree)
        XCTAssertEqual(smallSummary.size, 3)
        XCTAssertEqual(smallSummary.totalCells, 9)
        XCTAssertEqual(smallSummary.occupiedCells, 7)
        XCTAssertEqual(smallSummary.emptyCells, 2)
        XCTAssertEqual(smallSummary.fillRatio, 7.0 / 9.0, accuracy: 0.0001)
        XCTAssertEqual(smallSummary.highestTile, 128)
        XCTAssertFalse(smallSummary.hasMergeableMove)

        let fiveByFive = GameBoard(
            cells: [
                [2, 0, 0, 0, 0],
                [0, 0, 0, 0, 0],
                [0, 0, 4, 4, 0],
                [0, 0, 0, 0, 0],
                [0, 0, 0, 0, 16]
            ],
            score: 40
        )
        let largeSummary = GameBoardSummary.from(board: fiveByFive)
        XCTAssertEqual(largeSummary.size, 5)
        XCTAssertEqual(largeSummary.totalCells, 25)
        XCTAssertEqual(largeSummary.occupiedCells, 4)
        XCTAssertEqual(largeSummary.emptyCells, 21)
        XCTAssertEqual(largeSummary.fillRatio, 4.0 / 25.0, accuracy: 0.0001)
        XCTAssertEqual(largeSummary.highestTile, 16)
        XCTAssertTrue(largeSummary.hasMergeableMove)
    }

    func testSummaryTracksGameSessionMoveAndUndo() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        var session = GameSession(board: board, bestScore: 0)
        var generator = SeededGenerator(seed: 777)

        let beforeMove = GameBoardSummary.from(board: session.board)
        XCTAssertEqual(beforeMove.occupiedCells, 2)
        XCTAssertEqual(beforeMove.highestTile, 2)
        XCTAssertEqual(beforeMove.score, 0)
        XCTAssertTrue(beforeMove.hasMergeableMove)

        let outcome = session.applyMove(.left, generator: &generator)
        XCTAssertTrue(outcome.moved)
        let afterMove = GameBoardSummary.from(board: session.board)
        XCTAssertEqual(afterMove.score, 4)
        XCTAssertGreaterThanOrEqual(afterMove.highestTile, 4)

        XCTAssertTrue(session.undo())
        let afterUndo = GameBoardSummary.from(board: session.board)
        XCTAssertEqual(afterUndo, beforeMove)
    }

    func testSummaryInitializerClampsNegativeEmptyCells() {
        let summary = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 19,
            emptyCells: -3,
            fillRatio: 1.0,
            highestTile: 2048,
            score: 1000,
            status: .playing,
            hasMergeableMove: false
        )

        XCTAssertEqual(summary.emptyCells, 0)
        XCTAssertEqual(summary.occupiedCells, 0)
    }
}
