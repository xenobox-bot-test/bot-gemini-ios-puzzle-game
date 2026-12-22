import XCTest
@testable import PuzzleGameCore

final class GameBoardMoveScoringTests: XCTestCase {
    func testMergeScoreForDirectionsAndDeadlockedBoard() {
        let board = GameBoard(
            cells: [
                [2, 2, 4, 8],
                [4, 8, 16, 32],
                [8, 16, 32, 64],
                [16, 32, 64, 128]
            ],
            score: 0
        )
        XCTAssertEqual(board.mergeScore(for: .left), 4)
        XCTAssertEqual(board.mergeScore(for: .right), 4)
        XCTAssertEqual(board.mergeScore(for: .up), 0)
        XCTAssertEqual(board.mergeScore(for: .down), 0)

        let deadlocked = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 100
        )
        for direction in MoveDirection.allCases {
            XCTAssertEqual(deadlocked.mergeScore(for: direction), 0)
        }
        XCTAssertNil(deadlocked.bestMoveDirection())
    }

    func testBestMoveDirectionPrefersHighestScoreGained() {
        let board = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        XCTAssertEqual(board.mergeScore(for: .up), 32)
        XCTAssertEqual(board.mergeScore(for: .down), 32)
        XCTAssertEqual(board.mergeScore(for: .left), 4)
        XCTAssertEqual(board.mergeScore(for: .right), 4)
        XCTAssertEqual(board.bestMoveDirection(), .up)
    }

    func testBestMoveDirectionBreaksTiesByMergedCountThenCaseOrder() {
        let board = GameBoard(
            cells: [
                [4, 4, 4, 4],
                [8, 16, 32, 8],
                [2, 32, 64, 8],
                [64, 128, 256, 512]
            ],
            score: 0
        )
        XCTAssertEqual(board.mergeScore(for: .up), 16)
        XCTAssertEqual(board.mergeScore(for: .down), 16)
        XCTAssertEqual(board.mergeScore(for: .left), 16)
        XCTAssertEqual(board.mergeScore(for: .right), 16)
        XCTAssertEqual(board.bestMoveDirection(), .left)
    }

    func testBestMoveDirectionOnSlideOnlyAndEmptyBoards() {
        let slideOnly = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 0
        )
        XCTAssertEqual(slideOnly.bestMoveDirection(), .up)
        XCTAssertNil(GameBoard(size: 4).bestMoveDirection())
    }
}
