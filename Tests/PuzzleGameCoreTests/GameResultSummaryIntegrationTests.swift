import XCTest
@testable import PuzzleGameCore

final class GameResultSummaryIntegrationTests: XCTestCase {
    private func makeCoordinator(cells: [[Int]], score: Int = 0, bestScore: Int = 0) -> PuzzleGameCoordinator {
        let board = GameBoard(cells: cells, score: score)
        let session = GameSession(board: board, bestScore: max(bestScore, score))
        let store = InMemoryGameStateStore()
        try? store.save(session)
        return PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 101))
    }

    func testCoordinatorResultSummaryReflectsActiveDailyDateAndCombo() {
        let coordinator = makeCoordinator(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        coordinator.startDailyChallenge(date: date, size: .fourByFour)

        let summary = coordinator.currentResultSummary
        XCTAssertEqual(summary.outcome, .inProgress)
        XCTAssertNotNil(summary.dailyDateIdentifier)
        XCTAssertEqual(summary.boardSizeLabel, "4x4")
        XCTAssertEqual(summary.bestCombo, 0)
    }

    func testCoordinatorResultSummaryUpdatesToVictoryAfterWinningMerge() {
        let coordinator = makeCoordinator(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        _ = coordinator.submit(.left)
        let summary = coordinator.currentResultSummary

        XCTAssertEqual(summary.outcome, .won)
        XCTAssertEqual(summary.highestTile, 2048)
        XCTAssertEqual(summary.bestCombo, 1)
        XCTAssertEqual(summary.totalMoves, 1)
        XCTAssertEqual(summary.totalMerges, 1)
        XCTAssertTrue(summary.isNewBestScore)
        XCTAssertTrue(summary.shareText.contains("Result: Victory"))
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRootViewShowsResultSummaryCardOnlyWhenFinishedAndTriggersShare() {
        let playingBoard = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let playingState = PuzzleRootState.from(session: GameSession(board: playingBoard, bestScore: 2))
        let playingView = PuzzleRootView(
            state: playingState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(playingView.shouldShowResultSummaryCard)

        let finishedBoard = GameBoard(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)
        let combo = MergeComboSnapshot(currentCombo: 0, bestCombo: 4, totalMoves: 25, totalMerges: 11)
        let finishedState = PuzzleRootState.from(
            session: GameSession(board: finishedBoard, bestScore: 300),
            comboSnapshot: combo
        )

        var sharedText: String?
        let finishedView = PuzzleRootView(
            state: finishedState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            dailyDateIdentifier: "2026-12-25",
            onShareResult: { text in sharedText = text }
        )

        XCTAssertTrue(finishedView.shouldShowResultSummaryCard)
        XCTAssertEqual(finishedView.resultSummary.outcome, .gameOver)
        XCTAssertEqual(finishedView.resultSummary.bestCombo, 4)

        finishedView.triggerShareResult()
        XCTAssertNotNil(sharedText)
        XCTAssertTrue(sharedText?.contains("Puzzle Game Daily (2026-12-25) · 4x4") == true)
        XCTAssertTrue(sharedText?.contains("Best Combo: 4x") == true)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelExposesCurrentResultSummary() {
        let coordinator = makeCoordinator(cells: [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertEqual(viewModel.currentResultSummary.outcome, .inProgress)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.currentResultSummary.outcome, .won)
        XCTAssertEqual(viewModel.currentResultSummary.highestTile, 2048)
    }
    #endif
}
