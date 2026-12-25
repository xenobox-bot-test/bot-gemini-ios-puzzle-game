import XCTest
@testable import PuzzleGameCore

final class BoardMergeCountAndTargetMilestoneTests: XCTestCase {
    func testFromBoardCountsExactHorizontalAndVerticalMergePairs() {
        let board = GameBoard(
            size: 3,
            cells: [
                [2, 2, 4],
                [2, 8, 4],
                [16, 16, 16]
            ],
            score: 128,
            status: .playing
        )
        let summary = GameBoardSummary.from(board: board)
        XCTAssertTrue(summary.hasMergeableMove)
        XCTAssertEqual(summary.mergeablePairCount, 5)
        XCTAssertEqual(summary.mergeablePairsBadgeText, "5 merges")
    }

    func testSingularAndZeroMergeablePairBadgeText() {
        let singleBoard = GameBoard(
            size: 2,
            cells: [
                [2, 2],
                [4, 8]
            ],
            score: 0,
            status: .playing
        )
        let singleSummary = GameBoardSummary.from(board: singleBoard)
        XCTAssertEqual(singleSummary.mergeablePairCount, 1)
        XCTAssertEqual(singleSummary.mergeablePairsBadgeText, "1 merge")

        let noMergeBoard = GameBoard(
            size: 2,
            cells: [
                [2, 4],
                [8, 16]
            ],
            score: 0,
            status: .lost
        )
        let noMergeSummary = GameBoardSummary.from(board: noMergeBoard)
        XCTAssertEqual(noMergeSummary.mergeablePairCount, 0)
        XCTAssertEqual(noMergeSummary.mergeablePairsBadgeText, "No merges")
        XCTAssertEqual(noMergeSummary.boardDangerLevel, .critical)
    }

    func testNextTargetTileAndProgressScaling() {
        let midGame = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 8,
            emptyCells: 8,
            fillRatio: 0.5,
            highestTile: 512,
            score: 2000,
            status: .playing,
            hasMergeableMove: true,
            mergeablePairCount: 2
        )
        XCTAssertEqual(midGame.nextTargetTile, 2048)
        XCTAssertEqual(midGame.progressToNextTarget, 0.25, accuracy: 0.0001)

        let endless = GameBoardSummary(
            size: 4,
            totalCells: 16,
            occupiedCells: 10,
            emptyCells: 6,
            fillRatio: 0.625,
            highestTile: 2048,
            score: 20000,
            status: .playing,
            hasMergeableMove: true,
            mergeablePairCount: 3
        )
        XCTAssertEqual(endless.nextTargetTile, 4096)
        XCTAssertEqual(endless.progressToNextTarget, 0.5, accuracy: 0.0001)
    }

    func testBoardDangerLevelTransitions() {
        let safe = GameBoardSummary(
            size: 4, totalCells: 16, occupiedCells: 6, emptyCells: 10,
            fillRatio: 0.375, highestTile: 64, score: 100, status: .playing,
            hasMergeableMove: true, mergeablePairCount: 1
        )
        XCTAssertEqual(safe.boardDangerLevel, .safe)

        let caution = GameBoardSummary(
            size: 4, totalCells: 16, occupiedCells: 14, emptyCells: 2,
            fillRatio: 0.875, highestTile: 512, score: 4000, status: .playing,
            hasMergeableMove: true, mergeablePairCount: 1
        )
        XCTAssertEqual(caution.boardDangerLevel, .caution)

        let critical = GameBoardSummary(
            size: 4, totalCells: 16, occupiedCells: 16, emptyCells: 0,
            fillRatio: 1.0, highestTile: 512, score: 4000, status: .playing,
            hasMergeableMove: false, mergeablePairCount: 0
        )
        XCTAssertEqual(critical.boardDangerLevel, .critical)
    }

    func testLegacyInitializerInfersMergeablePairCount() {
        let withMerge = GameBoardSummary(
            size: 4, totalCells: 16, occupiedCells: 4, emptyCells: 12,
            fillRatio: 0.25, highestTile: 8, score: 16, status: .playing,
            hasMergeableMove: true
        )
        XCTAssertEqual(withMerge.mergeablePairCount, 1)

        let withoutMerge = GameBoardSummary(
            size: 4, totalCells: 16, occupiedCells: 4, emptyCells: 12,
            fillRatio: 0.25, highestTile: 8, score: 16, status: .playing,
            hasMergeableMove: false
        )
        XCTAssertEqual(withoutMerge.mergeablePairCount, 0)
    }
}
