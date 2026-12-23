import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintButtonTests: XCTestCase {
    func testMoveHintButtonAccessibilityHintForMergeSlideAndDeadlock() {
        let mergeBoard = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let mergeStore = InMemoryGameStateStore()
        try? mergeStore.save(GameSession(board: mergeBoard, bestScore: 0))
        let mergeScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: mergeStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 1)
                )
            )
        )
        XCTAssertEqual(
            mergeScreen.moveHintButtonAccessibilityHint,
            "Applies the suggested up move for +32 merge score"
        )
        XCTAssertNotNil(mergeScreen.body)

        let slideBoard = GameBoard(
            cells: [
                [0, 2, 4, 8],
                [2, 4, 8, 16],
                [4, 8, 16, 32],
                [8, 16, 32, 64]
            ],
            score: 0
        )
        let slideStore = InMemoryGameStateStore()
        try? slideStore.save(GameSession(board: slideBoard, bestScore: 0))
        let slideScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: slideStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 2)
                )
            )
        )
        XCTAssertEqual(
            slideScreen.moveHintButtonAccessibilityHint,
            "Applies the suggested up move"
        )

        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let deadlockedStore = InMemoryGameStateStore()
        try? deadlockedStore.save(GameSession(board: deadlockedBoard, bestScore: 500))
        let deadlockedScreen = PuzzleGameScreen(
            viewModel: PuzzleGameViewModel(
                coordinator: PuzzleGameCoordinator(
                    store: deadlockedStore,
                    defaultSize: .fourByFour,
                    generator: SeededGenerator(seed: 3)
                )
            )
        )
        XCTAssertEqual(
            deadlockedScreen.moveHintButtonAccessibilityHint,
            "No valid move is currently available"
        )
    }

    func testTriggerSuggestedMoveUpdatesViewModelAndDeadlockIsNoOp() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 19)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let initialBoard = viewModel.rootState.board

        screen.triggerSuggestedMove()
        XCTAssertTrue(viewModel.rootState.canUndo)
        XCTAssertNotEqual(viewModel.rootState.board, initialBoard)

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
        let deadlockedVM = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 23)
            )
        )
        let deadlockedScreen = PuzzleGameScreen(viewModel: deadlockedVM)
        deadlockedScreen.triggerSuggestedMove()
        XCTAssertEqual(deadlockedVM.rootState.board, deadlockedBoard)
        XCTAssertFalse(deadlockedVM.rootState.canUndo)
    }
}
#endif
