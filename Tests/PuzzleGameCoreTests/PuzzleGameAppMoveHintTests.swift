import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppMoveHintTests: XCTestCase {
    func testAppMoveHintMatchesSceneAndAssembly() {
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
            generator: SeededGenerator(seed: 81)
        )
        let app = PuzzleGameApp(
            assembly: assembly,
            dailyReferenceDate: Date(timeIntervalSince1970: 1_766_438_400)
        )
        let scene = app.makeScene()

        XCTAssertEqual(app.suggestedMoveDirection, .up)
        XCTAssertEqual(app.suggestedMoveDirection, scene.suggestedMoveDirection)
        XCTAssertEqual(app.mergeScore(for: .up), 32)
        XCTAssertEqual(app.mergeScore(for: .left), 4)
        XCTAssertEqual(app.moveHintAccessibilityLabel, scene.moveHintAccessibilityLabel)
        XCTAssertEqual(app.moveHintAccessibilityLabel, "Suggested move up, +32 merge score")
    }

    func testAppMoveHintUpdatesOnMoveAndRestoresOnUndo() {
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
            generator: SeededGenerator(seed: 83)
        )
        let app = PuzzleGameApp(
            assembly: assembly,
            dailyReferenceDate: Date(timeIntervalSince1970: 1_766_438_400)
        )

        XCTAssertEqual(app.suggestedMoveDirection, .left)
        XCTAssertEqual(app.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.suggestedMoveDirection, app.makeScene().suggestedMoveDirection)
        XCTAssertEqual(app.moveHintAccessibilityLabel, app.makeScene().moveHintAccessibilityLabel)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.suggestedMoveDirection, .left)
        XCTAssertEqual(app.mergeScore(for: .left), 4)
        XCTAssertEqual(app.moveHintAccessibilityLabel, "Suggested move left, +4 merge score")
    }
}
#endif
