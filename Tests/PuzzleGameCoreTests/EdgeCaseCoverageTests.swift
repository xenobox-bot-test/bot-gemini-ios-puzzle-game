import Foundation
import XCTest
@testable import PuzzleGameCore

final class EdgeCaseCoverageTests: XCTestCase {
    func testFiveByFiveBoardSupportsDeterministicStartAndMove() {
        var generator = SeededGenerator(seed: 2026)
        var board = GameBoard.startingNewGame(size: 5, targetValue: 2048, generator: &generator)

        XCTAssertEqual(board.size, 5)
        XCTAssertEqual(board.emptyPositions().count, 23)
        XCTAssertEqual(board.status, .playing)

        let outcome = board.move(.left, generator: &generator)
        XCTAssertEqual(board.cells.count, 5)
        XCTAssertTrue(board.cells.allSatisfy { $0.count == 5 })
        if outcome.moved {
            XCTAssertNotNil(outcome.spawnedPosition)
        } else {
            XCTAssertNil(outcome.spawnedPosition)
        }
    }

    func testFullBoardWithHorizontalAdjacentMatchRemainsPlaying() {
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 8, 8]
        ])

        XCTAssertTrue(board.canMove())
        XCTAssertEqual(board.status, .playing)
    }

    func testFullBoardWithVerticalAdjacentMatchRemainsPlaying() {
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 8],
            [4, 2, 4, 8]
        ])

        XCTAssertTrue(board.canMove())
        XCTAssertEqual(board.status, .playing)
    }

    func testWinningTileTakesPrecedenceWhenBoardHasNoMovesLeft() {
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2048]
        ])

        XCTAssertFalse(board.canMove())
        XCTAssertEqual(board.status, .won)
    }

    func testSinglePassMergePreventsChainMergeWithinSameMove() {
        var board = GameBoard(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        let outcome = board.moveWithoutSpawn(.left)

        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(outcome.scoreGained, 4)
        XCTAssertEqual(outcome.mergedCount, 1)
        XCTAssertEqual(board.cells[0], [4, 4, 8, 0])
    }

    func testGameBoardCodableRoundTripPreservesState() throws {
        var board = GameBoard(cells: [
            [2, 2, 4, 0],
            [8, 0, 0, 0],
            [0, 0, 16, 0],
            [0, 0, 0, 32]
        ], targetValue: 4096, score: 120)
        _ = board.moveWithoutSpawn(.left)

        let encoded = try JSONEncoder().encode(board)
        let decoded = try JSONDecoder().decode(GameBoard.self, from: encoded)

        XCTAssertEqual(decoded, board)
        XCTAssertEqual(decoded.targetValue, 4096)
        XCTAssertEqual(decoded.score, 124)
    }

    func testSwipeMapperAcceptsExactMinimumDistanceAndAxisRatioBoundaries() {
        let mapper = SwipeGestureMapper(minimumDistance: 24, axisDominanceRatio: 1.5)

        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 24, dy: 0)), .right)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: -24, dy: 0)), .left)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 0, dy: 24)), .up)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 0, dy: -24)), .down)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 30, dy: 20)), .right)
    }

    func testTileTransitionPlannerMergesRightmostPairAndSlidesRemainder() {
        let cells = [
            [2, 2, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]

        let transitions = TileTransitionPlanner.planMove(cells: cells, direction: .right)

        XCTAssertEqual(transitions, [
            .merged(
                from: [BoardPosition(row: 0, column: 2), BoardPosition(row: 0, column: 1)],
                to: BoardPosition(row: 0, column: 3),
                value: 4
            ),
            .slid(
                from: BoardPosition(row: 0, column: 0),
                to: BoardPosition(row: 0, column: 2),
                value: 2
            )
        ])
    }

    func testTileTransitionPlannerMergesUpwardColumnPair() {
        let cells = [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [2, 0, 0, 0],
            [2, 0, 0, 0]
        ]

        let transitions = TileTransitionPlanner.planMove(cells: cells, direction: .up)

        XCTAssertEqual(transitions, [
            .merged(
                from: [BoardPosition(row: 2, column: 0), BoardPosition(row: 3, column: 0)],
                to: BoardPosition(row: 0, column: 0),
                value: 4
            )
        ])
    }

    func testSeededGeneratorDiffersAcrossDistinctSeeds() {
        var first = SeededGenerator(seed: 1)
        var second = SeededGenerator(seed: 2)

        XCTAssertNotEqual(first.next(), second.next())
    }
}
