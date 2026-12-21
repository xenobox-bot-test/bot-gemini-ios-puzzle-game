import XCTest
@testable import PuzzleGameCore

final class GameSessionTests: XCTestCase {
    func testApplyMoveAccumulatesScoreAndUpdatesBestScore() {
        let board = GameBoard(cells: [
            [2, 2, 4, 4],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var session = GameSession(board: board, bestScore: 10)

        let outcome = session.applyMoveWithoutSpawn(.left)

        XCTAssertTrue(outcome.moved)
        XCTAssertEqual(session.currentScore, 12)
        XCTAssertEqual(session.bestScore, 12)
        XCTAssertTrue(session.canUndo)
    }

    func testUndoRestoresPreviousBoardAndScoreWhilePreservingBestScore() {
        let initialBoard = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var session = GameSession(board: initialBoard, bestScore: 0)

        _ = session.applyMoveWithoutSpawn(.left)
        XCTAssertEqual(session.currentScore, 8)
        XCTAssertEqual(session.bestScore, 8)

        let didUndo = session.undo()

        XCTAssertTrue(didUndo)
        XCTAssertEqual(session.board, initialBoard)
        XCTAssertEqual(session.currentScore, 0)
        XCTAssertEqual(session.bestScore, 8)
        XCTAssertFalse(session.canUndo)
    }

    func testEmptyAndDuplicateUndoReturnFalseSafely() {
        var generator = SeededGenerator(seed: 101)
        var session = GameSession(size: .fourByFour, generator: &generator)
        let startingBoard = session.board

        XCTAssertFalse(session.canUndo)
        XCTAssertFalse(session.undo())
        XCTAssertEqual(session.board, startingBoard)

        var deterministicSession = GameSession(board: GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        _ = deterministicSession.applyMoveWithoutSpawn(.left)
        XCTAssertTrue(deterministicSession.undo())
        XCTAssertFalse(deterministicSession.undo())
    }

    func testNoOpMoveDoesNotOverwriteUndoSnapshot() {
        let board = GameBoard(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var session = GameSession(board: board)
        var generator = SeededGenerator(seed: 55)

        let outcome = session.applyMove(.up, generator: &generator)

        XCTAssertFalse(outcome.moved)
        XCTAssertFalse(session.canUndo)
        XCTAssertEqual(session.board, board)
    }

    func testResetClearsUndoAndPreservesBestScoreUntilExplicitReset() {
        var session = GameSession(board: GameBoard(cells: [
            [8, 8, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        _ = session.applyMoveWithoutSpawn(.left)
        XCTAssertEqual(session.bestScore, 16)
        XCTAssertTrue(session.canUndo)

        var generator = SeededGenerator(seed: 77)
        session.reset(generator: &generator)

        XCTAssertEqual(session.currentScore, 0)
        XCTAssertEqual(session.bestScore, 16)
        XCTAssertFalse(session.canUndo)
        XCTAssertEqual(session.board.emptyPositions().count, 14)

        session.resetBestScore()
        XCTAssertEqual(session.bestScore, 0)
    }

    func testChangeBoardSizeSwitchesDimensionsResetsBoardAndPreservesBestScore() {
        var session = GameSession(board: GameBoard(cells: [
            [16, 16, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]))
        _ = session.applyMoveWithoutSpawn(.left)
        XCTAssertEqual(session.bestScore, 32)
        XCTAssertEqual(session.selectedSize, .fourByFour)

        var generator = SeededGenerator(seed: 88)
        session.changeBoardSize(.fiveByFive, generator: &generator)

        XCTAssertEqual(session.selectedSize, .fiveByFive)
        XCTAssertEqual(session.board.size, 5)
        XCTAssertEqual(session.board.emptyPositions().count, 23)
        XCTAssertEqual(session.currentScore, 0)
        XCTAssertEqual(session.bestScore, 32)
        XCTAssertFalse(session.canUndo)
    }

    func testBoardSizeOptionLabelsMatchDimensions() {
        XCTAssertEqual(BoardSizeOption.fourByFour.label, "4x4")
        XCTAssertEqual(BoardSizeOption.fiveByFive.label, "5x5")
        XCTAssertEqual(BoardSizeOption.allCases.map(\.rawValue), [4, 5])
    }
}
