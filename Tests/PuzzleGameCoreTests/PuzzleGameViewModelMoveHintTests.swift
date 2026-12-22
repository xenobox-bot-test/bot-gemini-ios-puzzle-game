import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelMoveHintTests: XCTestCase {
    func testMoveHintMatchesCoordinatorInitially() {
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

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 31)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertEqual(viewModel.suggestedMoveDirection, .up)
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        XCTAssertEqual(viewModel.mergeScore(for: .up), 32)
        XCTAssertEqual(viewModel.mergeScore(for: .down), 32)
        XCTAssertEqual(viewModel.mergeScore(for: .left), 4)
        XCTAssertEqual(viewModel.mergeScore(for: .right), 4)
    }

    func testMoveHintUpdatesOnMoveAndRestoresOnUndo() {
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

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 19)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertEqual(viewModel.suggestedMoveDirection, .left)
        XCTAssertEqual(viewModel.mergeScore(for: .left), 4)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.suggestedMoveDirection, coordinator.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), coordinator.mergeScore(for: direction))
        }

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.suggestedMoveDirection, .left)
        XCTAssertEqual(viewModel.mergeScore(for: .left), 4)
    }

    func testMoveHintIsNilOnDeadlockedBoard() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 200))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 5)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)

        XCTAssertNil(viewModel.suggestedMoveDirection)
        for direction in MoveDirection.allCases {
            XCTAssertEqual(viewModel.mergeScore(for: direction), 0)
        }
    }
}
#endif
