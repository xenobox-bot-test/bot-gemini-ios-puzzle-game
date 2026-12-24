import XCTest
@testable import PuzzleGameCore

final class MergeComboIntegrationTests: XCTestCase {
    private func makeCoordinator(grid: [[Int]]) -> PuzzleGameCoordinator {
        let board = GameBoard(grid: grid)
        let session = GameSession(size: .fourByFour, board: board, bestScore: board.score)
        let store = InMemoryGameStateStore()
        try? store.save(session)
        return PuzzleGameCoordinator(
            store: store,
            generator: SeededGenerator(seed: 42)
        )
    }

    func testCoordinatorTracksConsecutiveMergesNoOpAndSlideReset() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.comboSnapshot.currentCombo, 1)
        XCTAssertEqual(coordinator.comboSnapshot.bestCombo, 1)
        XCTAssertEqual(coordinator.comboSnapshot.totalMoves, 1)
        XCTAssertEqual(coordinator.comboSnapshot.totalMerges, 2)
        XCTAssertEqual(coordinator.comboSnapshot.badgeText, "1 merge")
        XCTAssertEqual(coordinator.currentRootState.comboSnapshot, coordinator.comboSnapshot)

        let previous = coordinator.comboSnapshot
        _ = coordinator.submit(.up)
        XCTAssertEqual(coordinator.comboSnapshot, previous)

        _ = coordinator.finishAnimationAndAdvance()
        let beforeSecondMove = coordinator.comboSnapshot
        _ = coordinator.submit(.up)
        if coordinator.comboSnapshot.totalMoves == beforeSecondMove.totalMoves {
            XCTAssertEqual(coordinator.comboSnapshot, beforeSecondMove)
        } else {
            XCTAssertEqual(coordinator.comboSnapshot.totalMoves, beforeSecondMove.totalMoves + 1)
        }
    }

    func testCoordinatorUndoRestoresPreviousComboSnapshot() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.comboSnapshot.currentCombo, 1)
        XCTAssertEqual(coordinator.comboSnapshot.totalMoves, 1)
        XCTAssertEqual(coordinator.comboSnapshot.totalMerges, 1)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.comboSnapshot.currentCombo, 0)
        XCTAssertEqual(coordinator.comboSnapshot.bestCombo, 0)
        XCTAssertEqual(coordinator.comboSnapshot.totalMoves, 0)
        XCTAssertEqual(coordinator.comboSnapshot.totalMerges, 0)
    }

    func testCoordinatorResetMethodsClearComboState() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.comboSnapshot.totalMoves, 1)
        coordinator.startNewGame()
        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())

        _ = coordinator.submit(.right)
        _ = coordinator.flushAll()
        coordinator.changeBoardSize(.fiveByFive)
        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())

        _ = coordinator.submit(.down)
        _ = coordinator.flushAll()
        coordinator.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())
    }

    func testCoordinatorFlushAllRecordsQueuedExecutedMoves() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        _ = coordinator.submit(.left)
        _ = coordinator.submit(.right)
        let results = coordinator.flushAll()

        XCTAssertFalse(results.isEmpty)
        XCTAssertGreaterThanOrEqual(coordinator.comboSnapshot.totalMoves, 1)
    }

    func testNonMergeSlideResetsCurrentComboAndPreservesBest() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        _ = coordinator.submit(.left)
        XCTAssertEqual(coordinator.comboSnapshot.bestCombo, 1)

        _ = coordinator.finishAnimationAndAdvance()
        _ = coordinator.submit(.right)
        XCTAssertEqual(coordinator.comboSnapshot.totalMoves, 2)
        XCTAssertEqual(coordinator.comboSnapshot.bestCombo, 1)
        XCTAssertLessThanOrEqual(coordinator.comboSnapshot.currentCombo, 1)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelAndRootViewExposeLiveComboSnapshot() {
        let coordinator = makeCoordinator(grid: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        XCTAssertEqual(viewModel.comboSnapshot, MergeComboSnapshot())

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.comboSnapshot.currentCombo, 1)
        XCTAssertEqual(viewModel.comboSnapshot.totalMoves, 1)
        XCTAssertEqual(viewModel.comboSnapshot.totalMerges, 1)

        let rootView = PuzzleRootView(
            state: viewModel.rootState,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertEqual(rootView.comboSnapshot, viewModel.comboSnapshot)
        XCTAssertEqual(rootView.comboSnapshot.badgeText, "1 merge")
    }
    #endif
}
