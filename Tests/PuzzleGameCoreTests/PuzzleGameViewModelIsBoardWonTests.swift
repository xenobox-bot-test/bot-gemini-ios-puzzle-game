import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelIsBoardWonTests: XCTestCase {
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

    func testPlayingBoardReportsFalse() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)

        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let viewModel = makeViewModel(cells: cells, score: 4096)

        XCTAssertTrue(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let viewModel = makeViewModel(cells: cells, score: 512)

        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }

    func testMergeToWinUndoAndStartNewGameUpdateIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertFalse(viewModel.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.send(.undo)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.isBoardWon)
        viewModel.send(.startNewGame)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }
}
#endif
