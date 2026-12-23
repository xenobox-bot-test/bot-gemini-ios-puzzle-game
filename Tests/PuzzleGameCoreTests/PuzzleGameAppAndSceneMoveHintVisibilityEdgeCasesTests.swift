import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneMoveHintVisibilityEdgeCasesTests: XCTestCase {
    func testFileBackedReloadPreservesHiddenMoveHintsOnAppAndScene() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("app-scene-move-hint-visibility-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 71)
        )
        firstAssembly.settingsViewModel.toggleMoveHints()

        let reloadedAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 71)
        )
        let scene = PuzzleGameAppScene(assembly: reloadedAssembly)
        let app = PuzzleGameApp(assembly: reloadedAssembly)

        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)
        XCTAssertNil(scene.makeRootScreen().makeRootView().onHint)
        XCTAssertNil(app.makeScene().makeRootScreen().makeRootView().onHint)

        reloadedAssembly.settingsViewModel.toggleMoveHints()
        let restoredAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: directory,
            generator: SeededGenerator(seed: 71)
        )
        let restoredScene = PuzzleGameAppScene(assembly: restoredAssembly)
        let restoredApp = PuzzleGameApp(assembly: restoredAssembly)

        XCTAssertTrue(restoredScene.isMoveHintVisible)
        XCTAssertTrue(restoredApp.isMoveHintVisible)
        XCTAssertNotNil(restoredScene.makeRootScreen().makeRootView().onHint)
        XCTAssertNotNil(restoredApp.makeScene().makeRootScreen().makeRootView().onHint)
    }

    func testDeadlockedBoardWithHiddenMoveHintsKeepsAppAndSceneNoOp() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 256
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: deadlockedBoard, bestScore: 256))
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 73)
        )
        assembly.settingsViewModel.toggleMoveHints()

        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)
        let rootView = scene.makeRootScreen().makeRootView()

        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)
        XCTAssertNil(rootView.onHint)
        rootView.triggerHint()
        XCTAssertEqual(assembly.gameViewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 256)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }

    func testUnrelatedSettingsMutationsPreserveHiddenMoveHintsOnAppAndScene() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 79)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        assembly.settingsViewModel.toggleMoveHints()
        assembly.settingsViewModel.send(.toggleSound)
        assembly.settingsViewModel.send(.toggleHaptics)
        assembly.settingsViewModel.send(.toggleReducedMotion)
        for theme in PuzzleTheme.allCases {
            assembly.settingsViewModel.send(.selectTheme(theme))
            XCTAssertFalse(scene.isMoveHintVisible)
            XCTAssertFalse(app.isMoveHintVisible)
            XCTAssertNil(scene.makeRootScreen().makeRootView().onHint)
            XCTAssertNil(app.makeScene().makeRootScreen().makeRootView().onHint)
        }
    }
}
#endif
