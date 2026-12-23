import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenRootViewOnHintIntegrationTests: XCTestCase {
    func testScreenRootViewOnHintAppliesSuggestedMoveAndMatchesHints() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 19)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()
        let initialBoard = viewModel.rootState.board

        XCTAssertNotNil(rootView.onHint)
        XCTAssertEqual(rootView.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
        XCTAssertEqual(rootView.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)

        rootView.triggerHint()
        XCTAssertTrue(viewModel.rootState.canUndo)
        XCTAssertNotEqual(viewModel.rootState.board, initialBoard)
        XCTAssertNotNil(screen.body)
    }

    func testScreenRootViewOnHintOnDeadlockedBoardIsNoOp() {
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
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 29)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()

        XCTAssertEqual(rootView.moveHintButtonAccessibilityHint, "No valid move is currently available")
        rootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 500)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }
}
#endif
