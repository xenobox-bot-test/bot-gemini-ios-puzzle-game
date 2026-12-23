import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardTotalCellsTests: XCTestCase {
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

    func testFourByFourBoardReportsSixteenTotalCells() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 2, 0, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(viewModel.boardTotalCells, 16)
    }

    func testFiveByFiveBoardMatchesRootStateTotalCells() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 8, 0, 0],
            [0, 16, 0, 0, 0],
            [0, 0, 32, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0]
        ], size: .fiveByFive, score: 64)

        XCTAssertEqual(viewModel.boardTotalCells, 25)
        XCTAssertEqual(viewModel.boardTotalCells, viewModel.rootState.boardTotalCells)
    }

    func testFullBoardSatisfiesOccupancyInvariant() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(viewModel.boardTotalCells, 16)
        XCTAssertEqual(viewModel.boardTotalCells, viewModel.boardOccupiedCells + viewModel.boardEmptyCells)
    }
}
#endif
