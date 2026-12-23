import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintVisibilityTests: XCTestCase {
    func testMoveHintVisibilityAndRootViewOnHintFollowShowMoveHintsSetting() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: board, bestScore: 0))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: gameStore,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 7)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: settingsViewModel
        )

        XCTAssertTrue(screen.isMoveHintVisible)
        let enabledRootView = screen.makeRootView()
        XCTAssertNotNil(enabledRootView.onHint)

        settingsViewModel.toggleMoveHints()
        XCTAssertFalse(screen.isMoveHintVisible)
        let disabledRootView = screen.makeRootView()
        XCTAssertNil(disabledRootView.onHint)

        let boardBefore = viewModel.rootState.board
        disabledRootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.board, boardBefore)
        XCTAssertFalse(viewModel.rootState.canUndo)

        settingsViewModel.toggleMoveHints()
        XCTAssertTrue(screen.isMoveHintVisible)
        let reEnabledRootView = screen.makeRootView()
        XCTAssertNotNil(reEnabledRootView.onHint)
        reEnabledRootView.triggerHint()
        XCTAssertTrue(viewModel.rootState.canUndo)
        XCTAssertNotEqual(viewModel.rootState.board, boardBefore)
    }

    func testResetDefaultsRestoresMoveHintVisibilityAndRootViewOnHint() {
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        settingsViewModel.toggleMoveHints()

        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 11)
            )
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: settingsViewModel
        )

        XCTAssertFalse(screen.isMoveHintVisible)
        XCTAssertNil(screen.makeRootView().onHint)

        settingsViewModel.send(.resetDefaults)
        XCTAssertTrue(screen.isMoveHintVisible)
        XCTAssertNotNil(screen.makeRootView().onHint)
    }
}
#endif
