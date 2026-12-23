import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardOccupiedCellsTests: XCTestCase {
    private func makePair(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testEmptyBoardHasZeroOccupiedCells() {
        let (_, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardOccupiedCells, 0)
    }

    func testPartiallyFilledBoardMatchesViewModelOccupiedCells() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardOccupiedCells, 5)
        XCTAssertEqual(screen.boardOccupiedCells, viewModel.boardOccupiedCells)
    }

    func testFullBoardHasAllCellsOccupied() {
        let (_, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(screen.boardOccupiedCells, 16)
    }
}
#endif
