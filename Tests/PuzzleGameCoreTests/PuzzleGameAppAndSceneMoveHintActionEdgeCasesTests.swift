import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneMoveHintActionEdgeCasesTests: XCTestCase {
    private func makeAssembly(board: GameBoard, bestScore: Int, seed: UInt64) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: bestScore))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardReportsNoValidMoveAndTriggerIsNoOp() {
        let emptyBoard = GameBoard(
            cells: Array(repeating: Array(repeating: 0, count: 4), count: 4),
            score: 0
        )
        let assembly = makeAssembly(board: emptyBoard, bestScore: 0, seed: 11)
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()

        XCTAssertEqual(scene.moveHintButtonAccessibilityHint, "No valid move is currently available")
        XCTAssertEqual(app.moveHintButtonAccessibilityHint, "No valid move is currently available")

        scene.triggerSuggestedMove()
        app.triggerSuggestedMove()
        XCTAssertEqual(assembly.gameViewModel.rootState.board, emptyBoard)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }

    func testDeadlockedBoardReportsNoValidMoveAndTriggerIsNoOp() {
        let deadlockedBoard = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 500
        )
        let assembly = makeAssembly(board: deadlockedBoard, bestScore: 500, seed: 19)
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()

        XCTAssertEqual(scene.moveHintButtonAccessibilityHint, "No valid move is currently available")
        XCTAssertEqual(app.moveHintButtonAccessibilityHint, "No valid move is currently available")

        scene.triggerSuggestedMove()
        app.triggerSuggestedMove()
        XCTAssertEqual(assembly.gameViewModel.rootState.board, deadlockedBoard)
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 500)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }

    func testBoardSizeSelectionKeepsSceneAndAppHintsAligned() {
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 31)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()

        for size in BoardSizeOption.allCases {
            assembly.gameViewModel.send(.selectBoardSize(size))
            XCTAssertEqual(app.moveHintButtonAccessibilityHint, scene.moveHintButtonAccessibilityHint)
            if let direction = app.suggestedMoveDirection {
                let score = app.mergeScore(for: direction)
                let expected = score > 0
                    ? "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
                    : "Applies the suggested \(direction.rawValue) move"
                XCTAssertEqual(app.moveHintButtonAccessibilityHint, expected)
            } else {
                XCTAssertEqual(app.moveHintButtonAccessibilityHint, "No valid move is currently available")
            }
        }
    }

    func testDailyChallengeStartTriggerAndRetryRestoreHint() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let assembly = PuzzleGameAppAssembly(
            gameStore: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 47)
        )
        let app = PuzzleGameApp(assembly: assembly, dailyReferenceDate: date)

        assembly.gameViewModel.startDailyChallenge(date: date, size: .fourByFour)
        let initialBoard = assembly.gameViewModel.rootState.board
        let initialHint = app.moveHintButtonAccessibilityHint

        app.triggerSuggestedMove()
        XCTAssertTrue(assembly.gameViewModel.rootState.canUndo)

        assembly.gameViewModel.retryCurrentDailyChallenge(fallbackDate: date)
        XCTAssertEqual(assembly.gameViewModel.rootState.board, initialBoard)
        XCTAssertEqual(app.moveHintButtonAccessibilityHint, initialHint)
        XCTAssertFalse(assembly.gameViewModel.rootState.canUndo)
    }
}
#endif
