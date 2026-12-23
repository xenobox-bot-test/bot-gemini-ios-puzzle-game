import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelApplySuggestedMoveEdgeCasesTests: XCTestCase {
    func testConsecutiveApplySuggestedMoveAndFlushQueueRemainConsistent() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.applySuggestedMove()
        viewModel.applySuggestedMove()
        viewModel.send(.flushQueue)

        XCTAssertEqual(viewModel.suggestedMoveDirection, viewModel.rootState.board.bestMoveDirection())
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, viewModel.rootState.moveHintAccessibilityLabel)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), viewModel.rootState.mergeScore(for: direction))
        }
    }

    func testBoardSizeSelectionUpdatesViewModelMoveHint() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 23)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        for size in BoardSizeOption.allCases {
            viewModel.send(.selectBoardSize(size))
            XCTAssertEqual(viewModel.rootState.selectedSize, size)
            XCTAssertEqual(viewModel.suggestedMoveDirection, viewModel.dispatcher.coordinator.suggestedMoveDirection)
            XCTAssertEqual(viewModel.moveHintAccessibilityLabel, viewModel.rootState.moveHintAccessibilityLabel)
            for direction in MoveDirection.allCases {
                XCTAssertEqual(viewModel.mergeScore(for: direction), viewModel.dispatcher.coordinator.mergeScore(for: direction))
            }
        }
    }

    func testApplySuggestedMoveOnEmptyBoardIsNoOp() {
        let emptyBoard = GameBoard(
            cells: Array(repeating: Array(repeating: 0, count: 4), count: 4),
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: emptyBoard, bestScore: 0))
        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 37)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertNil(viewModel.suggestedMoveDirection)
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, "No move available")

        viewModel.applySuggestedMove()
        XCTAssertEqual(viewModel.rootState.board, emptyBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }

    func testDailyChallengeStartMoveAndRetryRestoreMoveHint() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 51)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_700_000_000)

        viewModel.startDailyChallenge(date: date, size: .fourByFour)
        let initialBoard = viewModel.rootState.board
        let initialHint = viewModel.suggestedMoveDirection
        let initialLabel = viewModel.moveHintAccessibilityLabel

        viewModel.applySuggestedMove()
        XCTAssertTrue(viewModel.rootState.canUndo)

        viewModel.retryCurrentDailyChallenge(fallbackDate: date)
        XCTAssertEqual(viewModel.rootState.board, initialBoard)
        XCTAssertEqual(viewModel.suggestedMoveDirection, initialHint)
        XCTAssertEqual(viewModel.moveHintAccessibilityLabel, initialLabel)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }
}
#endif
