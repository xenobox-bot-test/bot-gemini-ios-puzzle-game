import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenRootViewOnHintEdgeCasesTests: XCTestCase {
    func testEmptyBoardRootViewHintIsNoOp() {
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
                generator: SeededGenerator(seed: 15)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let rootView = screen.makeRootView()

        XCTAssertNotNil(rootView.onHint)
        XCTAssertEqual(rootView.moveHintButtonAccessibilityHint, "No valid move is currently available")
        rootView.triggerHint()
        XCTAssertEqual(viewModel.rootState.board, emptyBoard)
        XCTAssertEqual(viewModel.rootState.currentScore, 0)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }

    func testBoardSizeSelectionKeepsRootViewAndScreenHintsAligned() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 27)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)

        for size in BoardSizeOption.allCases {
            viewModel.send(.selectBoardSize(size))
            let rootView = screen.makeRootView()
            XCTAssertEqual(rootView.state.selectedSize, size)
            XCTAssertEqual(rootView.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
            XCTAssertEqual(rootView.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)
            XCTAssertNotNil(rootView.body)
        }
    }

    func testConsecutiveRootViewHintsFlushQueueAndUndo() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 39)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)

        screen.makeRootView().triggerHint()
        screen.makeRootView().triggerHint()
        viewModel.send(.flushQueue)

        let afterFlush = screen.makeRootView()
        XCTAssertEqual(afterFlush.suggestedMoveDirection, viewModel.rootState.board.bestMoveDirection())
        XCTAssertEqual(afterFlush.moveHintButtonAccessibilityHint, screen.moveHintButtonAccessibilityHint)

        let beforeUndo = viewModel.rootState.board
        viewModel.send(.undo)
        XCTAssertNotEqual(viewModel.rootState.board, beforeUndo)
        let afterUndo = screen.makeRootView()
        XCTAssertEqual(afterUndo.moveHintAccessibilityLabel, screen.moveHintAccessibilityLabel)
    }

    func testDailyChallengeStartRootViewHintAndRetryRestoreState() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 53)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: date)

        screen.triggerDailyChallengeAction()
        let initialBoard = viewModel.rootState.board
        let initialHint = screen.makeRootView().moveHintButtonAccessibilityHint

        screen.makeRootView().triggerHint()
        XCTAssertTrue(viewModel.rootState.canUndo)

        screen.triggerDailyChallengeAction()
        XCTAssertEqual(viewModel.rootState.board, initialBoard)
        XCTAssertEqual(screen.makeRootView().moveHintButtonAccessibilityHint, initialHint)
        XCTAssertFalse(viewModel.rootState.canUndo)
    }
}
#endif
