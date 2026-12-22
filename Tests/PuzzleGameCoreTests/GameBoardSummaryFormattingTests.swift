import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryFormattingTests: XCTestCase {
    func testFillPercentageClampsAndRounds() {
        let low = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 0,
            emptyCells: 16,
            fillRatio: -0.25,
            highestTile: 0,
            score: 0,
            status: .playing,
            hasMergeableMove: false
        )
        XCTAssertEqual(low.fillPercentage, 0)

        let mid = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 5,
            emptyCells: 11,
            fillRatio: 5.0 / 16.0,
            highestTile: 8,
            score: 20,
            status: .playing,
            hasMergeableMove: true
        )
        XCTAssertEqual(mid.fillPercentage, 31)

        let high = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 16,
            emptyCells: 0,
            fillRatio: 1.5,
            highestTile: 2048,
            score: 4096,
            status: .won,
            hasMergeableMove: false
        )
        XCTAssertEqual(high.fillPercentage, 100)
    }

    func testAccessibilityDescriptionForPlayingWonAndLostBoards() {
        let playingBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let playingSummary = GameBoardSummary.from(board: playingBoard)
        XCTAssertEqual(
            playingSummary.accessibilityDescription,
            "4 by 4 board, 19% full, highest tile 4, score 12, playing, merge available"
        )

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
        XCTAssertEqual(
            wonSummary.accessibilityDescription,
            "4 by 4 board, 13% full, highest tile 2048, score 4096, won, no merges available"
        )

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
        XCTAssertEqual(
            lostSummary.accessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 320, lost, no merges available"
        )
    }
}
