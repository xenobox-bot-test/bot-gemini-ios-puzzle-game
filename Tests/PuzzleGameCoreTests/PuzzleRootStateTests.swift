import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateTests: XCTestCase {
    func testPlayingSessionMapsHiddenOverlayAndAccessibilityLabels() {
        let board = GameBoard(cells: [
            [2, 4, 0, 0],
            [0, 0, 8, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 16)
        let session = GameSession(board: board, bestScore: 64)

        let state = PuzzleRootState.from(session: session)

        XCTAssertEqual(state.currentScore, 16)
        XCTAssertEqual(state.bestScore, 64)
        XCTAssertFalse(state.canUndo)
        XCTAssertEqual(state.selectedSize, .fourByFour)
        XCTAssertEqual(state.overlayState, .hidden)
        XCTAssertEqual(state.statusAnnouncement, "Score 16, highest tile 8")
        XCTAssertEqual(state.headerAccessibilityLabel, "Score 16, Best 64, Board 4x4")
        XCTAssertEqual(state.boardAccessibilityLabel, "4x4 puzzle board, highest tile 8")
    }

    func testWonAndLostSessionsMapOverlayAndStatusAnnouncements() {
        let wonBoard = GameBoard(cells: [
            [2048, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 12340)
        let wonState = PuzzleRootState.from(session: GameSession(board: wonBoard, bestScore: 12340))
        XCTAssertEqual(wonState.overlayState, .won(finalScore: 12340))
        XCTAssertEqual(wonState.statusAnnouncement, "You won with score 12340")

        let lostBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 420)
        let lostState = PuzzleRootState.from(session: GameSession(board: lostBoard, bestScore: 500))
        XCTAssertEqual(lostState.overlayState, .gameOver(finalScore: 420))
        XCTAssertEqual(lostState.statusAnnouncement, "Game over with score 420")
    }

    func testRootStateFromControllerTracksMoveUndoAndSizeChange() {
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        var controller = RapidInputController(session: GameSession(board: board))
        var generator = SeededGenerator(seed: 1234)

        _ = controller.submit(.left, generator: &generator)
        let afterMove = PuzzleRootState.from(controller: controller)
        XCTAssertTrue(afterMove.canUndo)
        XCTAssertEqual(afterMove.currentScore, 4)
        XCTAssertEqual(afterMove.bestScore, 4)

        _ = controller.undo()
        let afterUndo = PuzzleRootState.from(controller: controller)
        XCTAssertFalse(afterUndo.canUndo)
        XCTAssertEqual(afterUndo.currentScore, 0)
        XCTAssertEqual(afterUndo.bestScore, 4)

        controller.changeBoardSize(.fiveByFive, generator: &generator)
        let afterResize = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(afterResize.selectedSize, .fiveByFive)
        XCTAssertEqual(afterResize.board.size, 5)
        XCTAssertTrue(afterResize.boardAccessibilityLabel.hasPrefix("5x5 puzzle board"))
    }
}
