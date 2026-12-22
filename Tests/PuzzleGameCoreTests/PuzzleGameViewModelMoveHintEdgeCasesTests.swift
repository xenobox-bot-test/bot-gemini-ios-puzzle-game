import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelMoveHintEdgeCasesTests: XCTestCase {
    func testMoveHintIgnoresShortSwipeAndRestoresAfterValidSwipeAndUndo() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 41)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.send(.swipe(SwipeVector(dx: 5, dy: 0)))
        XCTAssertEqual(viewModel.suggestedMoveDirection, .left)
        XCTAssertEqual(viewModel.mergeScore(for: .left), 8)
        XCTAssertEqual(viewModel.mergeScore(for: .up), 0)

        viewModel.send(.swipe(SwipeVector(dx: -60, dy: 0)))
        viewModel.send(.flushQueue)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.suggestedMoveDirection, .left)
        XCTAssertEqual(viewModel.mergeScore(for: .left), 8)
    }

    func testMoveHintTracksBoardSizeSelectionRoundTrip() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 43)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.currentBoardSummary.size, 5)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(viewModel.currentBoardSummary.size, 4)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }
    }

    func testMoveHintMatchesDailyChallengeRetryAndStartNewGame() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 47)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let date = Date(timeIntervalSince1970: 1_760_000_000)

        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        let initialSuggestion = viewModel.suggestedMoveDirection
        let initialScores = MoveDirection.allCases.map { viewModel.mergeScore(for: $0) }

        viewModel.send(.move(.left))
        viewModel.send(.flushQueue)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)

        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(viewModel.suggestedMoveDirection, initialSuggestion)
        XCTAssertEqual(MoveDirection.allCases.map { viewModel.mergeScore(for: $0) }, initialScores)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }
    }
}
#endif
