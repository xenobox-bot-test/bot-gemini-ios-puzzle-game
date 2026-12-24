import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardHighestTileTests: XCTestCase {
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

    func testEmptyBoardReportsZeroHighestTile() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardHighestTile, 0)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let assembly = makeAssembly(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(assembly.boardHighestTile, 64)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let assembly = makeAssembly(cells: cells, size: .fiveByFive, score: 4000)

        XCTAssertEqual(assembly.boardHighestTile, 2048)
        XCTAssertEqual(assembly.boardHighestTile, assembly.gameViewModel.boardHighestTile)
    }
}
#endif
