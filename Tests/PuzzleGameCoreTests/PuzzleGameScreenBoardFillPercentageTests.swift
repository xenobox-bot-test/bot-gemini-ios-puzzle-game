import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardFillPercentageTests: XCTestCase {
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

    func testEmptyBoardReportsZeroFillPercentage() {
        let (viewModel, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardFillPercentage, 0)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyFillPercentage() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(screen.boardFillPercentage, 50)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
    }

    func testFullBoardReportsHundredFillPercentage() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(screen.boardFillPercentage, 100)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
    }

    func testFiveByFiveBoardMatchesViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let (viewModel, screen) = makePair(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(screen.boardFillPercentage, 8)
        XCTAssertEqual(screen.boardFillPercentage, viewModel.boardFillPercentage)
    }
}
#endif
