import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardHasMergeableMoveTests: XCTestCase {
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

    func testEmptyBoardReportsNoMergeableMove() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(assembly.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontal = makeAssembly(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontal.boardHasMergeableMove)
        XCTAssertEqual(horizontal.boardHasMergeableMove, horizontal.gameViewModel.boardHasMergeableMove)

        let vertical = makeAssembly(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vertical.boardHasMergeableMove)
        XCTAssertEqual(vertical.boardHasMergeableMove, vertical.gameViewModel.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let assembly = makeAssembly(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(assembly.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let assembly = makeAssembly(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(assembly.boardHasMergeableMove)
        XCTAssertEqual(assembly.boardHasMergeableMove, assembly.gameViewModel.boardHasMergeableMove)
    }
}
#endif
