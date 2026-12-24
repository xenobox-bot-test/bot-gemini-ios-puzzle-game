import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenIsBoardLostTests: XCTestCase {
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

    func testPlayingBoardReportsFalse() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells)

        XCTAssertFalse(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let (viewModel, screen) = makePair(cells: cells, score: 4096)

        XCTAssertFalse(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 512)

        XCTAssertTrue(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
    }

    func testStartNewGameResetsLostStateOnScreen() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 512)
        XCTAssertTrue(screen.isBoardLost)

        viewModel.send(.startNewGame)
        XCTAssertFalse(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
    }
}
#endif
