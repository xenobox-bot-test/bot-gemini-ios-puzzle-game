import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppSceneMoveHintTests: XCTestCase {
    func testAppSceneMoveHintMatchesAssemblyAndScreen() {
        let board = GameBoard(
            cells: [
                [2, 2, 4, 16],
                [4, 8, 32, 16],
                [8, 16, 64, 32],
                [16, 32, 128, 64]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 61)
        )
        let scene = PuzzleGameAppScene(
            assembly: assembly,
            dailyReferenceDate: Date(timeIntervalSince1970: 1_766_438_400)
        )
        let screen = scene.makeRootScreen()

        XCTAssertEqual(scene.suggestedMoveDirection, .up)
        XCTAssertEqual(scene.suggestedMoveDirection, assembly.gameViewModel.suggestedMoveDirection)
        XCTAssertEqual(scene.mergeScore(for: .up), 32)
        XCTAssertEqual(scene.mergeScore(for: .left), 4)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")
    }

    func testAppSceneMoveHintUpdatesOnMoveAndRestoresOnUndo() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 67)
        )
        let scene = PuzzleGameAppScene(
            assembly: assembly,
            dailyReferenceDate: Date(timeIntervalSince1970: 1_766_438_400)
        )

        XCTAssertEqual(scene.suggestedMoveDirection, .left)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.suggestedMoveDirection, assembly.gameViewModel.suggestedMoveDirection)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, scene.makeRootScreen().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.suggestedMoveDirection, .left)
        XCTAssertEqual(scene.mergeScore(for: .left), 4)
        XCTAssertEqual(scene.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")
    }
}
#endif
