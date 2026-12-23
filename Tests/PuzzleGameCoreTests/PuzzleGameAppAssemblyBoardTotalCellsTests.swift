import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardTotalCellsTests: XCTestCase {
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

    func testFourByFourBoardReportsSixteenTotalCells() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.boardTotalCells)
    }

    func testFiveByFiveBoardReportsTwentyFiveTotalCells() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let assembly = makeAssembly(cells: cells, size: .fiveByFive)

        XCTAssertEqual(assembly.boardTotalCells, 25)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.boardTotalCells)
    }

    func testPartiallyFilledBoardMatchesOccupiedPlusEmptyCells() {
        let assembly = makeAssembly(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardOccupiedCells + assembly.boardEmptyCells, assembly.boardTotalCells)
    }
}
#endif
