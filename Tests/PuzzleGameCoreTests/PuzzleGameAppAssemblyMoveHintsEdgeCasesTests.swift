import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyMoveHintsEdgeCasesTests: XCTestCase {
    func testRepeatedAssemblyTogglesSyncWithSceneAndApp() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 109)
        )
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        assembly.toggleMoveHints()
        assembly.toggleMoveHints()
        XCTAssertTrue(assembly.isMoveHintVisible)
        XCTAssertTrue(scene.isMoveHintVisible)
        XCTAssertTrue(app.isMoveHintVisible)
        XCTAssertNotNil(assembly.makeScreen().makeRootView().onHint)

        assembly.toggleMoveHints()
        XCTAssertFalse(assembly.isMoveHintVisible)
        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)
        XCTAssertNil(assembly.makeScreen().makeRootView().onHint)
    }

    func testDeadlockedBoardAfterAssemblyToggleKeepsHintNoOpAndSummaryUpdated() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 512
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: deadlockedBoard, bestScore: 512))
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 113)
        )

        assembly.toggleMoveHints()
        let screen = assembly.makeScreen()
        let rootView = screen.makeRootView()

        XCTAssertFalse(assembly.isMoveHintVisible)
        XCTAssertNil(rootView.onHint)
        XCTAssertTrue(screen.screenAccessibilitySummary.contains("Move hints disabled"))
        rootView.triggerHint()
        XCTAssertEqual(assembly.gameViewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 512)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }

    func testUnrelatedSettingsChangesPreserveAssemblyHiddenMoveHints() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 127)
        )
        assembly.toggleMoveHints()
        assembly.settingsViewModel.send(.toggleSound)
        assembly.settingsViewModel.send(.toggleHaptics)
        assembly.settingsViewModel.send(.toggleReducedMotion)

        for theme in PuzzleTheme.allCases {
            assembly.settingsViewModel.send(.selectTheme(theme))
            XCTAssertFalse(assembly.isMoveHintVisible)
            XCTAssertFalse(assembly.makeScreen().isMoveHintVisible)
            XCTAssertNil(assembly.makeScreen().makeRootView().onHint)
        }
    }
}
#endif
