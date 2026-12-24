import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardScoreTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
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

    func testZeroScoreMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
        XCTAssertEqual(viewModel.boardScore, 0)
    }

    func testPositiveScoreMatchesRootState() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 128)

        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
        XCTAssertEqual(viewModel.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let viewModel = makeViewModel(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
        XCTAssertEqual(viewModel.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertEqual(viewModel.boardScore, 0)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardScore, 16)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardScore, 0)
        XCTAssertEqual(viewModel.boardScore, viewModel.rootState.boardScore)
    }
}
#endif
