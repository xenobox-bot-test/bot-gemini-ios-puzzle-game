import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeScreen(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> (PuzzleGameScreen, PuzzleGameViewModel, PuzzleSettingsViewModel) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: settingsViewModel
        )
        return (screen, viewModel, settingsViewModel)
    }

    func testTiedDirectionsAndMultiRowMergeScoresOnScreen() {
        let tiedBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (tiedScreen, tiedViewModel, _) = makeScreen(board: tiedBoard)
        XCTAssertEqual(tiedViewModel.mergeScore(for: .left), 8)
        XCTAssertEqual(tiedViewModel.mergeScore(for: .right), 8)
        XCTAssertEqual(tiedScreen.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedScreen.hasMergeableSuggestedMove)

        let multiRowBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (multiScreen, _, _) = makeScreen(board: multiRowBoard)
        XCTAssertEqual(multiScreen.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiScreen.hasMergeableSuggestedMove)
        XCTAssertTrue(multiScreen.moveHintAccessibilityLabel.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreOnScreen() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let (screen, _, _) = makeScreen(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(screen.suggestedMoveMergeScore, 4)
            XCTAssertTrue(screen.hasMergeableSuggestedMove)
            XCTAssertTrue(screen.moveHintAccessibilityLabel.contains("+4 merge score"))
        }
    }

    func testSuggestedMoveMergeScoreRemainsAccurateWhenMoveHintsHidden() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (screen, _, settingsViewModel) = makeScreen(board: board)

        XCTAssertTrue(screen.isMoveHintVisible)
        settingsViewModel.toggleMoveHints()
        XCTAssertFalse(screen.isMoveHintVisible)
        XCTAssertEqual(screen.suggestedMoveMergeScore, 12)
        XCTAssertTrue(screen.hasMergeableSuggestedMove)
    }

    func testUndoRestoresSuggestedMoveMergeScoreOnScreen() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (screen, viewModel, _) = makeScreen(board: board, seed: 42)
        let initialScore = screen.suggestedMoveMergeScore
        let initialFlag = screen.hasMergeableSuggestedMove

        screen.triggerSuggestedMove()
        XCTAssertEqual(viewModel.rootState.currentScore, 12)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertEqual(screen.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(screen.hasMergeableSuggestedMove, initialFlag)
    }
}
#endif
