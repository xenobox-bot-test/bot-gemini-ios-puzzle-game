import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardSummaryAccessibilityTests: XCTestCase {
    func testBoardSummaryAccessibilityLabelMatchesViewModelDescription() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 12
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 24))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 10)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            "4 by 4 board, 19% full, highest tile 4, score 12, playing, merge available"
        )
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )
        XCTAssertNotNil(screen.body)
    }

    func testBoardSummaryAccessibilityLabelUpdatesAfterMoveAndUndo() {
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
            generator: SeededGenerator(seed: 25)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let initial = screen.boardSummaryAccessibilityLabel

        viewModel.send(.move(.left))
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.contains("score 4"))

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardSummaryAccessibilityLabel, initial)
    }
}
#endif
