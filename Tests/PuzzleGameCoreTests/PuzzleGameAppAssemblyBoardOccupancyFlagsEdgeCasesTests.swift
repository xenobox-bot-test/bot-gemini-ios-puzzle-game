import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyAssembly = makeAssembly(cells: emptyCells, size: size)
            XCTAssertTrue(emptyAssembly.isBoardEmpty)
            XCTAssertFalse(emptyAssembly.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleAssembly = makeAssembly(cells: singleCells, size: size)
            XCTAssertFalse(singleAssembly.isBoardEmpty)
            XCTAssertFalse(singleAssembly.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullAssembly = makeAssembly(cells: fullCells, size: size)
            XCTAssertFalse(fullAssembly.isBoardEmpty)
            XCTAssertTrue(fullAssembly.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 100)

        XCTAssertFalse(assembly.isBoardEmpty)
        XCTAssertFalse(assembly.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let assembly = makeAssembly(cells: cells, seed: 13)
        XCTAssertTrue(assembly.isBoardFull)
        XCTAssertFalse(assembly.isBoardEmpty)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.isBoardFull, assembly.gameViewModel.isBoardFull)
        XCTAssertEqual(assembly.isBoardEmpty, assembly.gameViewModel.isBoardEmpty)

        assembly.gameViewModel.send(.undo)
        XCTAssertTrue(assembly.isBoardFull)
        XCTAssertFalse(assembly.isBoardEmpty)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.isBoardFull, assembly.gameViewModel.isBoardFull)
        XCTAssertEqual(assembly.isBoardEmpty, assembly.gameViewModel.isBoardEmpty)
    }
}
#endif
