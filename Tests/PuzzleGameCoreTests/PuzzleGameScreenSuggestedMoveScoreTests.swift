import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenSuggestedMoveScoreTests: XCTestCase {
    private func makeScreen(board: GameBoard, seed: UInt64 = 7) -> (PuzzleGameScreen, PuzzleGameViewModel) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
        let screen = PuzzleGameScreen(viewModel: viewModel)
        return (screen, viewModel)
    }

    func testSuggestedMoveMergeScoreOnMergeableBoard() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (screen, _) = makeScreen(board: board)

        XCTAssertEqual(screen.suggestedMoveMergeScore, 12)
        XCTAssertTrue(screen.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnSlideOnlyBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (screen, _) = makeScreen(board: board)

        XCTAssertEqual(screen.suggestedMoveMergeScore, 0)
        XCTAssertFalse(screen.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnDeadlockedBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let (screen, _) = makeScreen(board: board)

        XCTAssertEqual(screen.suggestedMoveMergeScore, 0)
        XCTAssertFalse(screen.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreUpdatesAfterTriggerSuggestedMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (screen, viewModel) = makeScreen(board: board, seed: 19)

        XCTAssertEqual(screen.suggestedMoveMergeScore, 4)
        XCTAssertTrue(screen.hasMergeableSuggestedMove)

        screen.triggerSuggestedMove()

        XCTAssertEqual(screen.suggestedMoveMergeScore, viewModel.suggestedMoveMergeScore)
        XCTAssertEqual(screen.hasMergeableSuggestedMove, viewModel.hasMergeableSuggestedMove)
    }
}
#endif
