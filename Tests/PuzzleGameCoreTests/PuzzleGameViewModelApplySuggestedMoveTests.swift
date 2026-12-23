import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelApplySuggestedMoveTests: XCTestCase {
    func testMoveHintAccessibilityLabelMatchesRootStateAndScreen() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 17)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, viewModel.rootState.moveHintAccessibilityLabel)
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
    }

    func testApplySuggestedMoveUpdatesBoardAndCanUndo() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 29)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let initialBoard = viewModel.rootState.board
        let initialHint = viewModel.suggestedMoveDirection
        XCTAssertNotNil(initialHint)

        viewModel.applySuggestedMove()
        XCTAssertTrue(viewModel.rootState.canUndo)
        XCTAssertNotEqual(viewModel.rootState.board, initialBoard)
        XCTAssertEqual(viewModel.suggestedMoveDirection, viewModel.rootState.board.bestMoveDirection())
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, viewModel.rootState.moveHintAccessibilityLabel)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.rootState.board, initialBoard)
        XCTAssertEqual(viewModel.suggestedMoveDirection, initialHint)
    }

    func testApplySuggestedMoveOnDeadlockedBoardIsNoOp() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: deadlockedBoard, bestScore: 500))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 41)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertNil(viewModel.suggestedMoveDirection)
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, "No move available")

        viewModel.applySuggestedMove()
        XCTAssertEqual(viewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 500)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }
}
#endif
