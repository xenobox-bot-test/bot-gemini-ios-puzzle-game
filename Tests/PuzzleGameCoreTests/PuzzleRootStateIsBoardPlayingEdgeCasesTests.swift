import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardPlayingEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: bestScore ?? score))
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeState(cells: emptyCells)
            XCTAssertTrue(playing.boardSummary.isPlaying)
            XCTAssertTrue(playing.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeState(cells: wonCells, score: 2048)
            XCTAssertFalse(won.boardSummary.isPlaying)
            XCTAssertFalse(won.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeState(cells: lostCells, score: 512)
            XCTAssertFalse(lost.boardSummary.isPlaying)
            XCTAssertFalse(lost.isBoardPlaying)
        }
    }

    func testFullMergeableBoardRemainsPlaying() {
        let cells = [
            [2, 2, 4, 8],
            [16, 32, 64, 128],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let state = makeState(cells: cells, score: 256)

        XCTAssertTrue(state.isBoardFull)
        XCTAssertTrue(state.boardHasMergeableMove)
        XCTAssertEqual(state.boardStatus, .playing)
        XCTAssertTrue(state.isBoardPlaying)
    }

    func testControllerFiveByFiveWinUndoAndResetSynchronizeIsBoardPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 1024
        cells[0][1] = 1024
        var generator = SeededGenerator(seed: 19)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session)

        XCTAssertTrue(PuzzleRootState.from(controller: controller).isBoardPlaying)

        _ = controller.submit(.left, generator: &generator)
        let wonState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(wonState.boardStatus, .won)
        XCTAssertFalse(wonState.isBoardPlaying)

        XCTAssertTrue(controller.undo())
        let undoneState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(undoneState.boardStatus, .playing)
        XCTAssertTrue(undoneState.isBoardPlaying)

        controller.reset(generator: &generator)
        let resetState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(resetState.boardStatus, .playing)
        XCTAssertTrue(resetState.isBoardPlaying)
    }
}
