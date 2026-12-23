import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleRootViewSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeRootView(
        board: GameBoard,
        theme: PuzzleTheme = .classic
    ) -> PuzzleRootView {
        let state = PuzzleRootState.from(session: GameSession(board: board, bestScore: board.score))
        return PuzzleRootView(
            state: state,
            palette: .forTheme(theme),
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
    }

    func testTiedDirectionsAndMultiRowMergeScoresOnRootView() {
        let tiedBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let tiedView = makeRootView(board: tiedBoard)
        XCTAssertEqual(tiedView.mergeScore(for: .left), 8)
        XCTAssertEqual(tiedView.mergeScore(for: .right), 8)
        XCTAssertEqual(tiedView.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedView.hasMergeableSuggestedMove)

        let multiRowBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let multiView = makeRootView(board: multiRowBoard)
        XCTAssertEqual(multiView.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiView.hasMergeableSuggestedMove)
        XCTAssertTrue(multiView.moveHintAccessibilityLabel.contains("+28 merge score"))
        XCTAssertTrue(multiView.moveHintButtonAccessibilityHint.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreOnRootView() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let view = makeRootView(board: GameBoard(cells: cells, score: 0))

            XCTAssertEqual(view.suggestedMoveMergeScore, 4)
            XCTAssertTrue(view.hasMergeableSuggestedMove)
            XCTAssertTrue(view.moveHintAccessibilityLabel.contains("+4 merge score"))
        }
    }

    func testAllThemesPreserveSuggestedMoveMergeScoreOnRootView() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        for theme in PuzzleTheme.allCases {
            let view = makeRootView(board: board, theme: theme)
            XCTAssertEqual(view.suggestedMoveMergeScore, 12)
            XCTAssertTrue(view.hasMergeableSuggestedMove)
        }
    }

    func testSlideOnlyBoardOmitsMergeScoreFromAccessibilityHint() {
        let board = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let view = makeRootView(board: board)

        XCTAssertEqual(view.suggestedMoveMergeScore, 0)
        XCTAssertFalse(view.hasMergeableSuggestedMove)
        XCTAssertFalse(view.moveHintButtonAccessibilityHint.contains("merge score"))
    }
}
#endif
