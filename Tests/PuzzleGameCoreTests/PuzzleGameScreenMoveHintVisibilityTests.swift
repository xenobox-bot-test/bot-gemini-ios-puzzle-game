import XCTest
@testable import PuzzleGameCore

final class PuzzleGameScreenMoveHintVisibilityTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveHintVisibilityAndRootViewOnHintFollowShowMoveHintsSetting() {
        let board = GameBoard(
            size: 4,
            tiles: [
                Tile(id: 1, value: 2, row: 0, col: 0),
                Tile(id: 2, value: 2, row: 0, col: 1)
            ]
        )
        let session = GameSession(board: board, score: 0, bestScore: 0, nextTileID: 3)
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(session)
        let viewModel = PuzzleGameViewModel(
            dispatcher: PuzzleGameActionDispatcher(
                store: gameStore,
                generator: FixedRandomNumberGenerator(values: [0])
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

        let movesBefore = viewModel.rootState.moves
        disabledRootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.moves, movesBefore)

        settingsViewModel.toggleMoveHints()
        XCTAssertTrue(screen.isMoveHintVisible)
        let reEnabledRootView = screen.makeRootView()
        XCTAssertNotNil(reEnabledRootView.onHint)
        reEnabledRootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.moves, movesBefore + 1)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testResetDefaultsRestoresMoveHintVisibilityAndRootViewOnHint() {
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        settingsViewModel.toggleMoveHints()

        let viewModel = PuzzleGameViewModel(
            dispatcher: PuzzleGameActionDispatcher(
                store: InMemoryGameStateStore(),
                generator: FixedRandomNumberGenerator(values: [0])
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
    #endif
}
