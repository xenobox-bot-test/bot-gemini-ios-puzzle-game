import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardHasMergeableMoveTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardReportsNoMergeableMove() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(viewModel.boardHasMergeableMove)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontal = makeViewModel(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontal.boardHasMergeableMove)
        XCTAssertEqual(horizontal.boardHasMergeableMove, horizontal.rootState.boardHasMergeableMove)

        let vertical = makeViewModel(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vertical.boardHasMergeableMove)
        XCTAssertEqual(vertical.boardHasMergeableMove, vertical.rootState.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(viewModel.boardHasMergeableMove)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let viewModel = makeViewModel(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(viewModel.boardHasMergeableMove)
        XCTAssertEqual(viewModel.boardHasMergeableMove, viewModel.rootState.boardHasMergeableMove)
    }
}
#endif
