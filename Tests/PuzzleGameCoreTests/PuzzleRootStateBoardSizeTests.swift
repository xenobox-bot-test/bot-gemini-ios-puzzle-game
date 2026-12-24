import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardSizeTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testFourByFourBoardSizeMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let state = makeState(cells: cells)

        XCTAssertEqual(state.boardSize, state.boardSummary.size)
        XCTAssertEqual(state.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let state = makeState(cells: cells)

        XCTAssertEqual(state.boardSize, state.boardSummary.size)
        XCTAssertEqual(state.boardSize, 5)
    }

    func testBoardSizeMatchesSelectedSizeAcrossAllOptions() {
        for option in BoardSizeOption.allCases {
            let n = option.rawValue
            let cells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let state = makeState(cells: cells)

            XCTAssertEqual(state.boardSize, option.rawValue)
            XCTAssertEqual(state.boardSize, state.selectedSize.rawValue)
            XCTAssertEqual(state.boardSize, state.boardSummary.size)
        }
    }

    func testBoardSizeFromControllerMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)

        XCTAssertEqual(state.boardSize, state.boardSummary.size)
        XCTAssertEqual(state.boardSize, 5)
    }
}
