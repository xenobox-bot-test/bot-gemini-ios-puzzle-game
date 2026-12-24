import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardWonEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: bestScore ?? score))
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeState(cells: emptyCells)
            XCTAssertFalse(playing.boardSummary.isWon)
            XCTAssertFalse(playing.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeState(cells: wonCells, score: 2048)
            XCTAssertTrue(won.boardSummary.isWon)
            XCTAssertTrue(won.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeState(cells: lostCells, score: 512)
            XCTAssertFalse(lost.boardSummary.isWon)
            XCTAssertFalse(lost.isBoardWon)
        }
    }

    func testFullMergeableBoardRemainsNotWon() {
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
        XCTAssertFalse(state.isBoardWon)
    }

    func testControllerFiveByFiveWinUndoAndResetSynchronizeIsBoardWon() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 1024
        cells[0][1] = 1024
        var generator = SeededGenerator(seed: 19)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        var controller = RapidInputController(session: session)

        XCTAssertFalse(PuzzleRootState.from(controller: controller).isBoardWon)

        _ = controller.submit(.left, generator: &generator)
        let wonState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(wonState.boardStatus, .won)
        XCTAssertTrue(wonState.isBoardWon)

        XCTAssertTrue(controller.undo())
        let undoneState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(undoneState.boardStatus, .playing)
        XCTAssertFalse(undoneState.isBoardWon)

        controller.reset(generator: &generator)
        let resetState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(resetState.boardStatus, .playing)
        XCTAssertFalse(resetState.isBoardWon)
    }
}
