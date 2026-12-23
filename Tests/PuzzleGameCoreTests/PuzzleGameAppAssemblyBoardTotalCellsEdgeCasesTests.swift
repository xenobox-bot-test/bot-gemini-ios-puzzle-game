import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardTotalCellsEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyAssembly = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(emptyAssembly.boardTotalCells, total)
            XCTAssertEqual(emptyAssembly.boardTotalCells, emptyAssembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(emptyAssembly.boardOccupiedCells + emptyAssembly.boardEmptyCells, emptyAssembly.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleAssembly = makeAssembly(cells: singleCells, size: size)
            XCTAssertEqual(singleAssembly.boardTotalCells, total)
            XCTAssertEqual(singleAssembly.boardTotalCells, singleAssembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(singleAssembly.boardOccupiedCells + singleAssembly.boardEmptyCells, singleAssembly.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullAssembly = makeAssembly(cells: fullCells, size: size)
            XCTAssertEqual(fullAssembly.boardTotalCells, total)
            XCTAssertEqual(fullAssembly.boardTotalCells, fullAssembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(fullAssembly.boardOccupiedCells + fullAssembly.boardEmptyCells, fullAssembly.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsSynchronizationAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let assembly = makeAssembly(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardOccupiedCells + assembly.boardEmptyCells, assembly.boardTotalCells)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.boardTotalCells)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.rootState.boardTotalCells)
        XCTAssertEqual(assembly.boardOccupiedCells + assembly.boardEmptyCells, assembly.boardTotalCells)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.boardTotalCells)
        XCTAssertEqual(assembly.boardOccupiedCells + assembly.boardEmptyCells, assembly.boardTotalCells)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardTotalCells, 16)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.boardTotalCells)
        XCTAssertEqual(assembly.boardTotalCells, assembly.gameViewModel.rootState.boardTotalCells)
        XCTAssertEqual(assembly.boardOccupiedCells + assembly.boardEmptyCells, assembly.boardTotalCells)
    }
}
#endif
