import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardAccessibilityDescriptionTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testEmptyBoardAccessibilityDescriptionMatchesState() {
        let view = makeRootView(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(view.boardAccessibilityDescription, view.state.boardAccessibilityDescription)
        XCTAssertEqual(
            view.boardAccessibilityDescription,
            "4 by 4 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )
    }

    func testMergeableBoardAccessibilityDescriptionIncludesMergeAvailable() {
        let view = makeRootView(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)

        XCTAssertEqual(view.boardAccessibilityDescription, view.state.boardAccessibilityDescription)
        XCTAssertEqual(
            view.boardAccessibilityDescription,
            "4 by 4 board, 25% full, highest tile 8, score 32, playing, merge available"
        )
    }

    func testFullLockedBoardAccessibilityDescriptionReportsLostAndNoMerges() {
        let view = makeRootView(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(view.boardAccessibilityDescription, view.state.boardAccessibilityDescription)
        XCTAssertEqual(
            view.boardAccessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 300, lost, no merges available"
        )
    }

    func testFiveByFiveBoardAccessibilityDescriptionMatchesState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let view = makeRootView(cells: cells, score: 16)

        XCTAssertEqual(view.boardAccessibilityDescription, view.state.boardAccessibilityDescription)
        XCTAssertEqual(
            view.boardAccessibilityDescription,
            "5 by 5 board, 8% full, highest tile 4, score 16, playing, no merges available"
        )
    }
}
#endif
