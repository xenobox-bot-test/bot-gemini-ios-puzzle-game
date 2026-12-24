import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardScoreEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zero = makeViewModel(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zero.boardScore, 0)
            XCTAssertEqual(zero.boardScore, zero.rootState.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scored = makeViewModel(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scored.boardScore, 2048)
            XCTAssertEqual(scored.boardScore, scored.rootState.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        let initialScore = viewModel.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(initialScore, viewModel.rootState.boardScore)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardScore, 16)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardScore, initialScore)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)

        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardScore, 0)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
    }

    func testSelectBoardSizeAndDailyChallengeResetBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(viewModel.boardScore, 512)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.boardScore, 0)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(viewModel.boardScore, 0)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
    }
}
#endif
