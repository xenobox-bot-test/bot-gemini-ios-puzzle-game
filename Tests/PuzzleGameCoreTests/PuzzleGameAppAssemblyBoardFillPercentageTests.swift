import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardFillPercentageTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardReportsZeroFillPercentage() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardFillPercentage, 0)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyFillPercentage() {
        let assembly = makeAssembly(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(assembly.boardFillPercentage, 50)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
    }

    func testFullBoardReportsHundredFillPercentage() {
        let assembly = makeAssembly(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(assembly.boardFillPercentage, 100)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
    }

    func testFiveByFiveBoardMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let assembly = makeAssembly(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(assembly.boardFillPercentage, 8)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
    }
}
#endif
