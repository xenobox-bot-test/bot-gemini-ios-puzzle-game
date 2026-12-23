import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyMoveHintActionsTests: XCTestCase {
    func testAssemblyMoveHintPropertiesAndTriggerMatchScreenSceneAndApp() {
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
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 131)
        )
        let screen = assembly.makeScreen()
        let scene = PuzzleGameAppScene(assembly: assembly)
        let app = PuzzleGameApp(assembly: assembly)

        XCTAssertNotNil(assembly.suggestedMoveDirection)
        XCTAssertEqual(assembly.suggestedMoveDirection, scene.suggestedMoveDirection)
        XCTAssertEqual(assembly.suggestedMoveDirection, app.suggestedMoveDirection)
        XCTAssertEqual(assembly.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
        XCTAssertEqual(assembly.moveHintAccessibilityLabel, scene.moveHintAccessibilityLabel)
        XCTAssertEqual(assembly.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)
        XCTAssertEqual(assembly.moveHintButtonAccessibilityHint, app.moveHintButtonAccessibilityHint)

        let boardBefore = assembly.gameViewModel.rootState.board
        assembly.triggerSuggestedMove()
        XCTAssertTrue(assembly.gameViewModel.rootState.canUndo)
        XCTAssertNotEqual(assembly.gameViewModel.rootState.board, boardBefore)
    }

    func testAssemblyMoveHintOnDeadlockedBoardIsNoOp() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 2048
        )
        let gameStore = InMemoryGameStateStore()
        try? gameStore.save(GameSession(board: deadlockedBoard, bestScore: 2048))
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 137)
        )

        XCTAssertNil(assembly.suggestedMoveDirection)
        XCTAssertEqual(assembly.moveHintAccessibilityLabel, "No move available")
        XCTAssertEqual(assembly.moveHintButtonAccessibilityHint, "No valid move is currently available")

        assembly.triggerSuggestedMove()
        XCTAssertEqual(assembly.gameViewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 2048)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }
}
#endif
