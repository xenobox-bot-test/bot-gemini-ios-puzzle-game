import XCTest
@testable import PuzzleGameCore

final class EndlessModeUIIntegrationTests: XCTestCase {
    func testDispatcherHandlesContinuePlayingEndlessAction() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 77))
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        XCTAssertTrue(dispatcher.currentRootState.canContinueEndless)
        XCTAssertFalse(dispatcher.currentRootState.isEndlessMode)

        let updated = dispatcher.dispatch(.continuePlayingEndless)
        XCTAssertFalse(updated.canContinueEndless)
        XCTAssertTrue(updated.isEndlessMode)
        XCTAssertTrue(updated.isBoardPlaying)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelContinuePlayingEndlessUpdatesState() {
        let store = InMemoryGameStateStore()
        let wonBoard = GameBoard(cells: [
            [2048, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        try? store.save(GameSession(board: wonBoard, bestScore: 2048))

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 88))
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertTrue(viewModel.canContinueEndless)
        XCTAssertFalse(viewModel.isEndlessMode)

        viewModel.continuePlayingEndless()
        XCTAssertFalse(viewModel.canContinueEndless)
        XCTAssertTrue(viewModel.isEndlessMode)
        XCTAssertTrue(viewModel.isBoardPlaying)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewTriggersContinueEndlessOnlyWhenAllowed() {
        var continueCount = 0
        let wonBoard = GameBoard(cells: [
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2048)
        let wonState = PuzzleRootState.from(session: GameSession(board: wonBoard, bestScore: 2048))
        let wonView = PuzzleRootView(
            state: wonState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onContinueEndless: { continueCount += 1 }
        )
        XCTAssertTrue(wonView.canContinueEndless)
        wonView.triggerContinueEndless()
        XCTAssertEqual(continueCount, 1)

        let playingBoard = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let playingState = PuzzleRootState.from(session: GameSession(board: playingBoard, bestScore: 0))
        let playingView = PuzzleRootView(
            state: playingState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            onContinueEndless: { continueCount += 1 }
        )
        XCTAssertFalse(playingView.canContinueEndless)
        playingView.triggerContinueEndless()
        XCTAssertEqual(continueCount, 1)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testSummaryCardViewInvokesContinueEndlessCallback() {
        var continued = false
        let summary = GameResultSummary(
            outcome: .won,
            score: 2048,
            bestScore: 2048,
            highestTile: 2048,
            boardSizeLabel: "4x4",
            bestCombo: 3,
            totalMoves: 50,
            totalMerges: 25
        )
        let card = GameResultSummaryCardView(
            summary: summary,
            onContinueEndless: { continued = true }
        )
        card.onContinueEndless?()
        XCTAssertTrue(continued)
    }
    #endif
}
