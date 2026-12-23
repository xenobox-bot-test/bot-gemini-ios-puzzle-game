import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintVisibilityEdgeCasesTests: XCTestCase {
    func testFileStoreReloadPreservesHiddenMoveHintAndNilOnHint() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("screen-move-hint-visibility-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("settings.json")

        let firstSettingsVM = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        firstSettingsVM.toggleMoveHints()

        let reloadedSettingsVM = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 31)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: reloadedSettingsVM)

        XCTAssertFalse(screen.isMoveHintVisible)
        XCTAssertNil(screen.makeRootView().onHint)
        XCTAssertNotNil(screen.body)

        reloadedSettingsVM.toggleMoveHints()
        let restoredSettingsVM = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        let restoredScreen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: restoredSettingsVM)
        XCTAssertTrue(restoredScreen.isMoveHintVisible)
        XCTAssertNotNil(restoredScreen.makeRootView().onHint)
    }

    func testDeadlockedBoardWithHiddenMoveHintsIsNoOpAndRendersBody() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 120
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: deadlockedBoard, bestScore: 120))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: gameStore,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 41)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        settingsViewModel.toggleMoveHints()
        let screen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: settingsViewModel)
        let rootView = screen.makeRootView()

        XCTAssertFalse(screen.isMoveHintVisible)
        XCTAssertNil(rootView.onHint)
        rootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 120)
        XCTAssertFalse(viewModel.rootState.canUndo)
        XCTAssertNotNil(screen.body)
    }

    func testRepeatedTogglesAndUnrelatedSettingsPreserveHiddenHintState() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 53)
            )
        )
        let settingsViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, settingsViewModel: settingsViewModel)

        settingsViewModel.toggleMoveHints()
        settingsViewModel.toggleMoveHints()
        XCTAssertTrue(screen.isMoveHintVisible)
        XCTAssertNotNil(screen.makeRootView().onHint)

        settingsViewModel.toggleMoveHints()
        settingsViewModel.send(.toggleSound)
        settingsViewModel.send(.toggleHaptics)
        settingsViewModel.send(.toggleReducedMotion)
        for theme in PuzzleTheme.allCases {
            settingsViewModel.send(.selectTheme(theme))
            XCTAssertFalse(screen.isMoveHintVisible)
            XCTAssertNil(screen.makeRootView().onHint)
        }
    }
}
#endif
