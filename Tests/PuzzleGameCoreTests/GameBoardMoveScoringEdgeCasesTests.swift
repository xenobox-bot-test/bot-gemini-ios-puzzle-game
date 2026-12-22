import XCTest
@testable import PuzzleGameCore

final class GameBoardMoveScoringEdgeCasesTests: XCTestCase {
    func testMergeScoreAndBestMoveDirectionOnThreeByThreeBoard() {
        let board3 = GameBoard(
            cells: [
                [2, 4, 8],
                [4, 8, 32],
                [8, 16, 16]
            ],
            score: 32
        )
        XCTAssertEqual(board3.mergeScore(for: .left), 32)
        XCTAssertEqual(board3.mergeScore(for: .right), 32)
        XCTAssertEqual(board3.mergeScore(for: .up), 0)
        XCTAssertEqual(board3.mergeScore(for: .down), 0)
        XCTAssertEqual(board3.bestMoveDirection(), .left)
    }

    func testMergeScoreAndBestMoveDirectionOnFiveByFiveBoard() {
        let board5 = GameBoard(
            cells: [
                [2, 4, 8, 16, 32],
                [4, 8, 16, 32, 64],
                [8, 16, 32, 64, 128],
                [16, 32, 64, 128, 128],
                [32, 64, 128, 256, 512]
            ],
            score: 1024
        )
        for direction in MoveDirection.allCases {
            XCTAssertEqual(board5.mergeScore(for: direction), 256)
        }
        XCTAssertEqual(board5.bestMoveDirection(), .up)

        let empty5 = GameBoard(size: 5)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(empty5.mergeScore(for: direction), 0)
        }
        XCTAssertNil(empty5.bestMoveDirection())
    }

    func testMergeScoreAndBestMoveDirectionDoNotMutateBoard() {
        let original = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 0, 4, 0],
                [0, 8, 8, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let snapshotCells = original.cells
        let snapshotScore = original.score
        XCTAssertEqual(original.mergeScore(for: .left), 28)
        XCTAssertEqual(original.mergeScore(for: .right), 28)
        XCTAssertEqual(original.mergeScore(for: .up), 0)
        XCTAssertEqual(original.mergeScore(for: .down), 0)
        XCTAssertEqual(original.bestMoveDirection(), .left)
        XCTAssertEqual(original.cells, snapshotCells)
        XCTAssertEqual(original.score, snapshotScore)
    }
}
