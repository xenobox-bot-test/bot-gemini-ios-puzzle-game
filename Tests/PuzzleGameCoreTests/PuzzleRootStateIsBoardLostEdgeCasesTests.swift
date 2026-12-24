import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateIsBoardLostEdgeCasesTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0, bestScore: Int? = nil) -> PuzzleRootState {
        let board = GameBoard(cells: cells, score: score)
        return PuzzleRootState.from(session: GameSession(board: board, bestScore: bestScore ?? score))
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeState(cells: emptyCells)
            XCTAssertFalse(playing.boardSummary.isLost)
            XCTAssertFalse(playing.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeState(cells: wonCells, score: 2048)
            XCTAssertFalse(won.boardSummary.isLost)
            XCTAssertFalse(won.isBoardLost)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeState(cells: lostCells, score: 512)
            XCTAssertTrue(lost.boardSummary.isLost)
            XCTAssertTrue(lost.isBoardLost)
        }
    }

    func testFullMergeableBoardRemainsNotLost() {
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
        XCTAssertFalse(state.isBoardLost)
    }

    func testControllerFiveByFiveLostAndResetSynchronizeIsBoardLost() {
        let lostCells = (0..<5).map { r in
            (0..<5).map { c in
                ((r + c) % 2 == 0) ? 2 : 4
            }
        }
        var generator = SeededGenerator(seed: 19)
        let session = GameSession(board: GameBoard(cells: lostCells, score: 1024), bestScore: 1024)
        var controller = RapidInputController(session: session)

        let lostState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(lostState.boardStatus, .lost)
        XCTAssertTrue(lostState.isBoardLost)

        controller.reset(generator: &generator)
        let resetState = PuzzleRootState.from(controller: controller)
        XCTAssertEqual(resetState.boardStatus, .playing)
        XCTAssertFalse(resetState.isBoardLost)
    }
}
