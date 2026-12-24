import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardScoreTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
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

    func testZeroScoreMatchesViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
        XCTAssertEqual(screen.boardScore, 0)
    }

    func testPositiveScoreMatchesViewModel() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 128)

        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
        XCTAssertEqual(screen.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let (viewModel, screen) = makePair(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
        XCTAssertEqual(screen.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateScreenBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        XCTAssertEqual(screen.boardScore, 0)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardScore, 16)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardScore, 0)
        XCTAssertEqual(screen.boardScore, viewModel.boardScore)
    }
}
#endif
