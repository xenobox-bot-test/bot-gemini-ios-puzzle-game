import XCTest
@testable import PuzzleGameCore

final class GameBoardTests: XCTestCase {
    func testStartingNewGameIsDeterministicForSameSeed() {
        var firstGenerator = SeededGenerator(seed: 42)
        var secondGenerator = SeededGenerator(seed: 42)

        let firstBoard = GameBoard.startingNewGame(generator: &firstGenerator)
        let secondBoard = GameBoard.startingNewGame(generator: &secondGenerator)

        XCTAssertEqual(firstBoard, secondBoard)
        XCTAssertEqual(firstBoard.emptyPositions().count, 14)
        XCTAssertEqual(firstBoard.score, 0)
        XCTAssertEqual(firstBoard.status, .playing)
    }

    func testMoveLeftMergesPairsOncePerRow() {
        var board = GameBoard(cells: [
            [2, 2, 2, 2],
            [4, 2, 2, 0],
            [0, 4, 0, 4],
            [2, 4, 8, 16]
        ])

        let outcome = board.moveWithoutSpawn(.left)

        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(outcome.scoreGained, 20)
        XCTAssertEqual(outcome.mergedCount, 4)
        XCTAssertEqual(board.score, 20)
        XCTAssertEqual(board.cells, [
            [4, 4, 0, 0],
            [4, 4, 0, 0],
            [8, 0, 0, 0],
            [2, 4, 8, 16]
        ])
    }

    func testMoveRightMergesFromRightEdge() {
        var board = GameBoard(cells: [
            [2, 2, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        let outcome = board.moveWithoutSpawn(.right)

        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(outcome.scoreGained, 4)
        XCTAssertEqual(board.cells[0], [0, 0, 2, 4])
    }

    func testMoveUpAndDownSlideColumnsAccurately() {
        var board = GameBoard(cells: [
            [2, 0, 0, 4],
            [2, 4, 0, 0],
            [0, 4, 0, 4],
            [4, 0, 0, 8]
        ])

        let upOutcome = board.moveWithoutSpawn(.up)
        XCTAssertTrue(upOutcome.moved)
        XCTAssertEqual(upOutcome.scoreGained, 20)
        XCTAssertEqual(board.cells, [
            [4, 8, 0, 8],
            [4, 0, 0, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        let downOutcome = board.moveWithoutSpawn(.down)
        XCTAssertTrue(downOutcome.moved)
        XCTAssertEqual(downOutcome.scoreGained, 24)
        XCTAssertEqual(board.cells, [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [8, 8, 0, 16]
        ])
    }

    func testNoOpMoveDoesNotSpawnOrChangeScore() {
        var board = GameBoard(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var generator = SeededGenerator(seed: 99)

        let outcome = board.move(.up, generator: &generator)

        XCTAssertFalse(outcome.moved)
        XCTAssertEqual(outcome.scoreGained, 0)
        XCTAssertNil(outcome.spawnedPosition)
        XCTAssertNil(outcome.spawnedValue)
        XCTAssertEqual(board.emptyPositions().count, 12)
    }

    func testMoveWithSpawnAddsSingleTileDeterministically() {
        var board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var generator = SeededGenerator(seed: 7)

        let outcome = board.move(.right, generator: &generator)

        XCTAssertTrue(outcome.moved)
        XCTAssertNotNil(outcome.spawnedPosition)
        XCTAssertTrue(outcome.spawnedValue == 2 || outcome.spawnedValue == 4)
        XCTAssertEqual(board.cells[0][3], 2)
        XCTAssertEqual(board.emptyPositions().count, 14)
    }

    func testReachingTargetSetsWonStatus() {
        var board = GameBoard(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        let outcome = board.moveWithoutSpawn(.left)

        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(board.highestTile(), 2048)
        XCTAssertEqual(board.status, .won)
    }

    func testFullBoardWithoutAdjacentMatchesIsLost() {
        let board = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ])

        XCTAssertFalse(board.canMove())
        XCTAssertEqual(board.status, .lost)
    }
}
