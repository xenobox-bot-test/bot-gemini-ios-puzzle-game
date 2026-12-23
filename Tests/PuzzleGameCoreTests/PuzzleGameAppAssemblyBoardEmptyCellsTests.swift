import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardEmptyCellsTests: XCTestCase {
    private func makeAssembly(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardHasAllCellsEmpty() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesViewModelEmptyCells() {
        let assembly = makeAssembly(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardEmptyCells, 11)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.boardEmptyCells)
    }

    func testFullBoardHasZeroEmptyCells() {
        let assembly = makeAssembly(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(assembly.boardEmptyCells, 0)
    }
}
#endif
