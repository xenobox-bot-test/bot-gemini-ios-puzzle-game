import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardHighestTileTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardReportsZeroHighestTile() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(viewModel.boardHighestTile, 0)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(viewModel.boardHighestTile, 64)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let viewModel = makeViewModel(cells: cells, size: .fiveByFive, score: 4000)

        XCTAssertEqual(viewModel.boardHighestTile, 2048)
        XCTAssertEqual(viewModel.boardHighestTile, viewModel.rootState.boardHighestTile)
    }
}
#endif
