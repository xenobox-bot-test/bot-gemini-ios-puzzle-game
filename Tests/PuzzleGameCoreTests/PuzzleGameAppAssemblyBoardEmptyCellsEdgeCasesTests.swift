import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardEmptyCellsEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyAssembly.boardEmptyCells, total)
            XCTAssertEqual(emptyAssembly.boardEmptyCells, emptyAssembly.gameViewModel.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleAssembly = makeAssembly(cells: singleCells, size: size)
            XCTAssertEqual(singleAssembly.boardEmptyCells, total - 1)
            XCTAssertEqual(singleAssembly.boardEmptyCells, singleAssembly.gameViewModel.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullAssembly = makeAssembly(cells: fullCells, size: size)
            XCTAssertEqual(fullAssembly.boardEmptyCells, 0)
            XCTAssertEqual(fullAssembly.boardEmptyCells, fullAssembly.gameViewModel.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 100)

        XCTAssertEqual(assembly.boardEmptyCells, 1)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.rootState.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let assembly = makeAssembly(cells: cells, seed: 13)
        XCTAssertEqual(assembly.boardEmptyCells, 0)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.rootState.boardEmptyCells)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardEmptyCells, 0)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.boardEmptyCells)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(assembly.boardEmptyCells, assembly.gameViewModel.rootState.boardEmptyCells)
    }
}
#endif
