import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintButtonEdgeCasesTests: XCTestCase {
    func testEmptyBoardReportsNoValidMoveAndTriggerIsNoOp() {
        let emptyBoard = GameBoard(
            cells: Array(repeating: Array(repeating: 0, count: 4), count: 4),
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: emptyBoard, bestScore: 0))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 11)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(screen.moveHintButtonAccessibilityHint, "No valid move is currently available")
        screen.triggerSuggestedMove()
        XCTAssertEqual(viewModel.rootState.board, emptyBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }

    func testBoardSizeSelectionUpdatesMoveHintButtonHint() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 29)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)

        for size in BoardSizeOption.allCases {
            viewModel.send(.selectBoardSize(size))
            if let direction = viewModel.suggestedMoveDirection {
                let score = viewModel.mergeScore(for: direction)
                let expected = score > 0
                    ? "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
                    : "Applies the suggested \(direction.rawValue) move"
                XCTAssertEqual(screen.moveHintButtonAccessibilityHint, expected)
            } else {
                XCTAssertEqual(screen.moveHintButtonAccessibilityHint, "No valid move is currently available")
            }
            XCTAssertNotNil(screen.body)
        }
    }

    func testConsecutiveTriggerAndFlushQueueRemainConsistent() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 43)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)

        screen.triggerSuggestedMove()
        screen.triggerSuggestedMove()
        viewModel.send(.flushQueue)

        if let direction = viewModel.suggestedMoveDirection {
            let score = viewModel.mergeScore(for: direction)
            let expected = score > 0
                ? "Applies the suggested \(direction.rawValue) move for +\(score) merge score"
                : "Applies the suggested \(direction.rawValue) move"
            XCTAssertEqual(screen.moveHintButtonAccessibilityHint, expected)
        } else {
            XCTAssertEqual(screen.moveHintButtonAccessibilityHint, "No valid move is currently available")
        }
    }

    func testDailyChallengeStartTriggerAndRetryRestoreHint() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 57)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: date)

        screen.triggerDailyChallengeAction()
        let initialBoard = viewModel.rootState.board
        let initialHint = screen.moveHintButtonAccessibilityHint

        screen.triggerSuggestedMove()
        XCTAssertTrue(viewModel.rootState.canUndo)

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(viewModel.rootState.board, initialBoard)
        XCTAssertEqual(screen.moveHintButtonAccessibilityHint, initialHint)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }
}
#endif
