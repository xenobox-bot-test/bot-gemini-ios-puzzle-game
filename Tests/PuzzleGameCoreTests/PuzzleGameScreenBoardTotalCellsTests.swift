import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardTotalCellsTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testFourByFourBoardReportsSixteenTotalCells() {
        let (_, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 2, 0, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardTotalCells, 16)
    }

    func testFiveByFiveBoardMatchesViewModelTotalCells() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 8, 0, 0],
            [0, 16, 0, 0, 0],
            [0, 0, 32, 0, 0],
            [0, 0, 0, 0, 0],
            [0, 0, 0, 0, 0]
        ], size: .fiveByFive, score: 64)

        XCTAssertEqual(screen.boardTotalCells, 25)
        XCTAssertEqual(screen.boardTotalCells, viewModel.boardTotalCells)
    }

    func testFullBoardSatisfiesOccupancyInvariant() {
        let (_, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(screen.boardTotalCells, 16)
        XCTAssertEqual(screen.boardTotalCells, screen.boardOccupiedCells + screen.boardEmptyCells)
    }
}
#endif
