import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneMoveHintActionTests: XCTestCase {
    private func makeInMemoryAssembly(seed: UInt64) -> PuzzleGameAppAssembly {
        PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testSceneAndAppButtonHintMatchRootScreen() {
        let assembly = makeInMemoryAssembly(seed: 17)
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        let screen = scene.makeRootScreen()

        XCTAssertEqual(scene.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)
        XCTAssertEqual(app.moveHintButtonAccessibilityHint, scene.moveHintButtonAccessibilityHint)
    }

    func testSceneTriggerSuggestedMoveUpdatesAssemblyState() {
        let assembly = makeInMemoryAssembly(seed: 29)
        let scene = PuzzleGameAppScene(assembly: assembly)
        let initialBoard = assembly.gameViewModel.rootState.board

        scene.triggerSuggestedMove()
        XCTAssertTrue(assembly.gameViewModel.rootState.canUndo)
        XCTAssertNotEqual(assembly.gameViewModel.rootState.board, initialBoard)
    }

    func testAppTriggerSuggestedMoveUpdatesAssemblyStateAndCanUndo() {
        let assembly = makeInMemoryAssembly(seed: 41)
        let app = PuzzleGameApp(assembly: assembly)
        let initialBoard = assembly.gameViewModel.rootState.board
        let initialHint = app.moveHintButtonAccessibilityHint

        app.triggerSuggestedMove()
        XCTAssertTrue(assembly.gameViewModel.rootState.canUndo)
        XCTAssertNotEqual(assembly.gameViewModel.rootState.board, initialBoard)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.gameViewModel.rootState.board, initialBoard)
        XCTAssertEqual(app.moveHintButtonAccessibilityHint, initialHint)
    }
}
#endif
