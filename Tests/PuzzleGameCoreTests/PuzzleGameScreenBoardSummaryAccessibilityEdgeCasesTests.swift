import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardSummaryAccessibilityEdgeCasesTests: XCTestCase {
    func testDailyChallengeAndScreenSummaryConsistency() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 13)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let fixedDate = Date(timeIntervalSince1970: 1_766_438_400)
        let screen = PuzzleGameScreen(viewModel: viewModel, dailyReferenceDate: fixedDate)

        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Standard,"))
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )

        screen.triggerDailyChallengeAction()
        XCTAssertTrue(screen.screenAccessibilitySummary.hasPrefix("Daily,"))
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.contains("score 0"))
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.contains("playing"))
    }

    func testBoardSizeChangesAndStartNewGameUpdateLabel() {
        let coordinator = PuzzleGameCoordinator(
            store: InMemoryGameStateStore(),
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 29)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.hasPrefix("5 by 5 board,"))
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.hasPrefix("4 by 4 board,"))

        viewModel.send(.startNewGame)
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.contains("score 0"))
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )
    }

    func testShortAndValidDragWithUndoUpdateLabel() {
        let board = GameBoard(
            cells: [
                [0, 2, 0, 2],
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
            generator: SeededGenerator(seed: 37)
        )
        let viewModel = PuzzleGameViewModel(coordinator: coordinator)
        let screen = PuzzleGameScreen(viewModel: viewModel)
        let initial = screen.boardSummaryAccessibilityLabel

        viewModel.handleDrag(dx: 2, dy: 0)
        XCTAssertEqual(screen.boardSummaryAccessibilityLabel, initial)

        viewModel.handleDrag(dx: -120, dy: 0)
        XCTAssertTrue(screen.boardSummaryAccessibilityLabel.contains("score 4"))
        XCTAssertEqual(
            screen.boardSummaryAccessibilityLabel,
            viewModel.currentBoardSummary.accessibilityDescription
        )

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardSummaryAccessibilityLabel, initial)
    }
}
#endif
