import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewBoardSizeTests: XCTestCase {
    private func makeRootView(cells: [[Int]], score: Int = 0) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testFourByFourBoardSizeMatchesState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let view = makeRootView(cells: cells)

        XCTAssertEqual(view.boardSize, view.state.boardSize)
        XCTAssertEqual(view.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesState() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let view = makeRootView(cells: cells)

        XCTAssertEqual(view.boardSize, view.state.boardSize)
        XCTAssertEqual(view.boardSize, 5)
    }

    func testBoardSizeMatchesSelectedSizeAcrossAllOptions() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let cells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let view = makeRootView(cells: cells)

            XCTAssertEqual(view.boardSize, n)
            XCTAssertEqual(view.boardSize, view.state.selectedSize.rawValue)
            XCTAssertEqual(view.boardSize, view.state.boardSize)
        }
    }

    func testBoardSizeFromControllerStateMatchesSummary() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let session = GameSession(board: GameBoard(cells: cells, score: 0), bestScore: 0)
        let controller = RapidInputController(session: session)
        let state = PuzzleRootState.from(controller: controller)
        let view = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )

        XCTAssertEqual(view.boardSize, view.state.boardSummary.size)
        XCTAssertEqual(view.boardSize, 5)
    }
}
#endif
