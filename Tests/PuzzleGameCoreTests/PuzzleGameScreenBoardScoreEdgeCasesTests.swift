import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardScoreEdgeCasesTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (zeroVM, zeroScreen) = makePair(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zeroScreen.boardScore, 0)
            XCTAssertEqual(zeroScreen.boardScore, zeroVM.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (scoredVM, scoredScreen) = makePair(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scoredScreen.boardScore, 2048)
            XCTAssertEqual(scoredScreen.boardScore, scoredVM.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveScreenBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        let initialScore = screen.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(initialScore, viewModel.boardScore)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardScore, 16)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardScore, initialScore)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)

        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardScore, 0)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
    }

    func testSelectBoardSizeAndDailyChallengeResetScreenBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(screen.boardScore, 512)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(screen.boardScore, 0)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(screen.boardScore, 0)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
    }
}
#endif
