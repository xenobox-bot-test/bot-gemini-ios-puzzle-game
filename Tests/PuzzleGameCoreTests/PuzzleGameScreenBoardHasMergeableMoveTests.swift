import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardHasMergeableMoveTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testEmptyBoardReportsNoMergeableMove() {
        let (viewModel, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(screen.boardHasMergeableMove)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let (hViewModel, hScreen) = makePair(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(hScreen.boardHasMergeableMove)
        XCTAssertEqual(hScreen.boardHasMergeableMove, hViewModel.boardHasMergeableMove)

        let (vViewModel, vScreen) = makePair(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vScreen.boardHasMergeableMove)
        XCTAssertEqual(vScreen.boardHasMergeableMove, vViewModel.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(screen.boardHasMergeableMove)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let (viewModel, screen) = makePair(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(screen.boardHasMergeableMove)
        XCTAssertEqual(screen.boardHasMergeableMove, viewModel.boardHasMergeableMove)
    }
}
#endif
