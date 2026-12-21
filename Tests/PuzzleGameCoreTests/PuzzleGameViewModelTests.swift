import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleGameViewModelTests: XCTestCase {
    func testDispatcherIgnoresSubThresholdSwipeAndProcessesValidDirections() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            swipeMapper: SwipeGestureMapper(minimumDistance: 24, axisDominanceRatio: 1.2),
            generator: SeededGenerator(seed: 901)
        )
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        let ignored = dispatcher.dispatch(.swipe(SwipeVector(dx: 5, dy: -5)))
        XCTAssertEqual(ignored.currentScore, 0)
        XCTAssertEqual(ignored.board, board)

        let moved = dispatcher.dispatch(.swipe(SwipeVector(dx: -80, dy: 0)))
        XCTAssertEqual(moved.currentScore, 4)
        XCTAssertEqual(moved.bestScore, 4)
        XCTAssertTrue(moved.canUndo)

        let afterUndo = dispatcher.dispatch(.undo)
        XCTAssertFalse(afterUndo.canUndo)
        XCTAssertEqual(afterUndo.currentScore, 0)
        XCTAssertEqual(afterUndo.bestScore, 4)
    }

    func testDispatcherHandlesResizeDailyChallengeAndNewGameActions() throws {
        let store = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 902))
        let dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)

        let resized = dispatcher.dispatch(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(resized.selectedSize, .fiveByFive)
        XCTAssertEqual(resized.board.size, 5)
        XCTAssertNil(coordinator.activeDailyDateIdentifier)

        let date = Date(timeIntervalSince1970: 1_797_811_200)
        let daily = dispatcher.dispatch(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(daily.selectedSize, .fourByFour)
        XCTAssertEqual(coordinator.activeDailyDateIdentifier, DailyChallengeSeed(date: date).dateIdentifier)

        let restarted = dispatcher.dispatch(.startNewGame)
        XCTAssertEqual(restarted.currentScore, 0)
        XCTAssertNil(coordinator.activeDailyDateIdentifier)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testViewModelPublishesStateUpdatesOnActionsAndDrag() throws {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try store.save(GameSession(board: board))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            swipeMapper: SwipeGestureMapper(minimumDistance: 24, axisDominanceRatio: 1.2),
            generator: SeededGenerator(seed: 903)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        var observedScores: [Int] = []
        let cancellable = viewModel.$rootState.sink { state in
            observedScores.append(state.currentScore)
        }
        defer { cancellable.cancel() }

        viewModel.handleDrag(dx: -100, dy: 0)
        XCTAssertEqual(viewModel.rootState.currentScore, 8)
        XCTAssertEqual(viewModel.rootState.bestScore, 8)
        XCTAssertTrue(observedScores.contains(8))

        let date = Date(timeIntervalSince1970: 1_797_897_600)
        viewModel.send(.startDailyChallenge(date: date, size: .fiveByFive))
        XCTAssertEqual(viewModel.rootState.selectedSize, .fiveByFive)
        XCTAssertEqual(viewModel.activeDailyDateIdentifier, DailyChallengeSeed(date: date).dateIdentifier)
        XCTAssertNil(viewModel.lastRestoreError)
        XCTAssertNil(viewModel.lastSaveError)
    }
    #endif
}
