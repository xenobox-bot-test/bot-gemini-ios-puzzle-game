import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenMoveHintAccessibilityEdgeCasesTests: XCTestCase {
    private func expectedLabel(for viewModel: PuzzleGameViewModel) -> String {
        guard let direction = viewModel.suggestedMoveDirection else {
            return "No move available"
        }
        let score = viewModel.mergeScore(for: direction)
        if score > 0 {
            return "Suggested move \(direction.rawValue), +\(score) merge score"
        }
        return "Suggested move \(direction.rawValue), slide only"
    }

    func testMoveHintAccessibilityLabelTracksSwipeAndUndo() {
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

        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 51)
            )
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: PuzzleSettingsViewModel(
                controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
            )
        )

        viewModel.send(.swipe(SwipeVector(dx: 5, dy: 0)))
        XCTAssertEqual(screen.moveHintAccessibilityLabel, "Suggested move left, +8 merge score")

        viewModel.send(.swipe(SwipeVector(dx: -60, dy: 0)))
        viewModel.send(.flushQueue)
        XCTAssertEqual(screen.moveHintAccessibilityLabel, expectedLabel(for: viewModel))

        viewModel.send(.undo)
        XCTAssertEqual(screen.moveHintAccessibilityLabel, "Suggested move left, +8 merge score")
    }

    func testMoveHintAccessibilityLabelTracksBoardSizeAndDailyChallenge() {
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: InMemoryGameStateStore(),
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: 53)
            )
        )
        let screen = PuzzleGameScreen(
            viewModel: viewModel,
            settingsViewModel: PuzzleSettingsViewModel(
                controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
            )
        )

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(screen.moveHintAccessibilityLabel, expectedLabel(for: viewModel))

        let date = Date(timeIntervalSince1970: 1_760_000_000)
        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        let initialLabel = screen.moveHintAccessibilityLabel
        XCTAssertEqual(initialLabel, expectedLabel(for: viewModel))

        viewModel.send(.move(.left))
        viewModel.send(.flushQueue)
        XCTAssertEqual(screen.moveHintAccessibilityLabel, expectedLabel(for: viewModel))

        viewModel.send(.startDailyChallenge(date: date, size: .fourByFour))
        XCTAssertEqual(screen.moveHintAccessibilityLabel, initialLabel)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.moveHintAccessibilityLabel, expectedLabel(for: viewModel))
    }
}
#endif
