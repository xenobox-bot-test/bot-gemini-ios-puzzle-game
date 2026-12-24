import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardHighestTileEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let emptyAssembly = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(emptyAssembly.boardHighestTile, 0)
            XCTAssertEqual(emptyAssembly.boardHighestTile, emptyAssembly.gameViewModel.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let singleAssembly = makeAssembly(cells: singleCells, size: size)
            XCTAssertEqual(singleAssembly.boardHighestTile, 2)
            XCTAssertEqual(singleAssembly.boardHighestTile, singleAssembly.gameViewModel.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let duplicateMaxAssembly = makeAssembly(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxAssembly.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxAssembly.boardHighestTile, duplicateMaxAssembly.gameViewModel.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(assembly.boardHighestTile, 8)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardHighestTile, 16)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.rootState.boardHighestTile)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardHighestTile, 8)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.rootState.boardHighestTile)
        XCTAssertGreaterThan(assembly.boardHighestTile, 0)
    }
}
#endif
