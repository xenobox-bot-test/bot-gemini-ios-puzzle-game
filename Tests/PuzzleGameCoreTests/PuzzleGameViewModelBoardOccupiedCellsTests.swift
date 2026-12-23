import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardOccupiedCellsTests: XCTestCase {
    private func makeViewModel(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardHasZeroOccupiedCells() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(viewModel.boardOccupiedCells, 0)
    }

    func testPartiallyFilledBoardMatchesRootStateOccupiedCells() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(viewModel.boardOccupiedCells, 5)
        XCTAssertEqual(viewModel.boardOccupiedCells, viewModel.rootState.boardOccupiedCells)
    }

    func testFullBoardHasAllCellsOccupied() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(viewModel.boardOccupiedCells, 16)
    }
}
#endif
