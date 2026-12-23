import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardEmptyCellsTests: XCTestCase {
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

    func testEmptyBoardHasAllCellsEmpty() {
        let (_, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesViewModelEmptyCells() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardEmptyCells, 11)
        XCTAssertEqual(screen.boardEmptyCells, viewModel.boardEmptyCells)
    }

    func testFullBoardHasZeroEmptyCells() {
        let (_, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(screen.boardEmptyCells, 0)
    }
}
#endif
