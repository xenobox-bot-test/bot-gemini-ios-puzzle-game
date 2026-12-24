import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardStatusEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: score))
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeState(cells: emptyCells)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.boardSummary.status)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeState(cells: wonCells, score: 4096)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.boardSummary.status)

            var lostCells = emptyCells
            for row in 0..<n {
                for col in 0..<n {
                    lostCells[row][col] = (row + col).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeState(cells: lostCells, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.boardSummary.status)
        }
    }

    func testControllerMergeToWinUndoAndResetSynchronizeBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        var generator = SeededGenerator(seed: 13)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session, maxQueueCapacity: 4)

        let initialState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(initialState.boardStatus, .playing)
        XCTAssertEqual(initialState.boardStatus, initialState.boardSummary.status)

        _ = controller.submit(.left, generator: &generator)
        let wonState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(wonState.boardStatus, .won)
        XCTAssertEqual(wonState.boardStatus, wonState.boardSummary.status)

        XCTAssertTrue(controller.undo())
        let undoneState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(undoneState.boardStatus, .playing)
        XCTAssertEqual(undoneState.boardStatus, undoneState.boardSummary.status)

        controller.reset(generator: &generator)
        let resetState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(resetState.boardStatus, .playing)
        XCTAssertEqual(resetState.boardStatus, resetState.boardSummary.status)
    }

    func testLostBoardWithMergeableOptionIsStillPlaying() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 4]
        ]
        let state = makeState(cells: cells, score: 1024)
        XCTAssertEqual(state.boardStatus, .playing)
        XCTAssertEqual(state.boardStatus, state.boardSummary.status)
    }
}
