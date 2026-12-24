import XCTest
@testable import PuzzleGameCore

final class PuzzleRootStateBoardAccessibilityDescriptionTests: XCTestCase {
    private func makeState(cells: [[Int]], score: Int = 0) -> PuzzleRootState {
        PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
    }

    func testEmptyBoardAccessibilityDescriptionMatchesSummary() {
        let state = makeState(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(state.boardAccessibilityDescription, state.boardSummary.accessibilityDescription)
        XCTAssertEqual(
            state.boardAccessibilityDescription,
            "4 by 4 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )
    }

    func testMergeableBoardAccessibilityDescriptionIncludesMergeAvailable() {
        let state = makeState(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)

        XCTAssertEqual(state.boardAccessibilityDescription, state.boardSummary.accessibilityDescription)
        XCTAssertEqual(
            state.boardAccessibilityDescription,
            "4 by 4 board, 25% full, highest tile 8, score 32, playing, merge available"
        )
    }

    func testFullLockedBoardAccessibilityDescriptionReportsLostAndNoMerges() {
        let state = makeState(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(state.boardAccessibilityDescription, state.boardSummary.accessibilityDescription)
        XCTAssertEqual(
            state.boardAccessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 300, lost, no merges available"
        )
    }

    func testFiveByFiveBoardAccessibilityDescriptionMatchesSummary() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let state = makeState(cells: cells, score: 16)

        XCTAssertEqual(state.boardAccessibilityDescription, state.boardSummary.accessibilityDescription)
        XCTAssertEqual(
            state.boardAccessibilityDescription,
            "5 by 5 board, 8% full, highest tile 4, score 16, playing, no merges available"
        )
    }
}
