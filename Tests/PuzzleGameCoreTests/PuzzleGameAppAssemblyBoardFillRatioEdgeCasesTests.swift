import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardFillRatioEdgeCasesTests: XCTestCase {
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
            let total = Double(n * n)
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyAssembly = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(emptyAssembly.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleAssembly = makeAssembly(cells: singleCells, size: size)
            XCTAssertEqual(singleAssembly.boardFillRatio, 1.0 / total, accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let fullAssembly = makeAssembly(cells: fullCells, size: size)
            XCTAssertEqual(fullAssembly.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingMatchesExpectedRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 100)

        XCTAssertEqual(assembly.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(assembly.boardFillRatio, assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
    }

    func testMoveUndoAndStartNewGameKeepBoardFillRatioSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let assembly = makeAssembly(cells: cells, seed: 13)
        XCTAssertEqual(assembly.boardFillRatio, 1.0, accuracy: 0.0001)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardFillRatio, assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardFillRatio, 1.0, accuracy: 0.0001)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardFillRatio, assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
    }
}
#endif
