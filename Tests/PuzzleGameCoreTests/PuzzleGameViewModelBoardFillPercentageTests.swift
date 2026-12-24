import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardFillPercentageTests: XCTestCase {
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

    func testEmptyBoardReportsZeroPercent() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(viewModel.boardFillPercentage, 0)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyPercent() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 8, 16],
            [16, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(viewModel.boardFillPercentage, 50)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
    }

    func testFullBoardReportsHundredPercent() {
        let viewModel = makeViewModel(cells: Array(repeating: Array(repeating: 2, count: 4), count: 4), score: 300)

        XCTAssertEqual(viewModel.boardFillPercentage, 100)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
    }

    func testFiveByFiveBoardRoundsPercentage() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[0][1] = 4
        let viewModel = makeViewModel(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(viewModel.boardFillPercentage, 8)
        XCTAssertEqual(viewModel.boardFillPercentage, viewModel.rootState.boardFillPercentage)
    }
}
#endif
