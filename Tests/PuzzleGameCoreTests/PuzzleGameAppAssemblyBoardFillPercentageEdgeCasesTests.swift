import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardFillPercentageEdgeCasesTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 19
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
            let empty = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardFillPercentage, 0)
            XCTAssertEqual(empty.boardFillPercentage, empty.gameViewModel.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeAssembly(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardFillPercentage, expectedSingle)
            XCTAssertEqual(single.boardFillPercentage, single.gameViewModel.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeAssembly(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardFillPercentage, 100)
            XCTAssertEqual(full.boardFillPercentage, full.gameViewModel.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)

        XCTAssertEqual(assembly.boardFillPercentage, 25)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(assembly.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(assembly.boardFillPercentage, 100)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardFillPercentage, 25)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardFillPercentage, assembly.gameViewModel.boardFillPercentage)
        XCTAssertGreaterThan(assembly.boardFillPercentage, 0)
    }
}
#endif
