import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorBoardHasMergeableMoveTests: XCTestCase {
    private func makeCoordinator(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardReportsNoMergeableMove() {
        let coordinator = makeCoordinator(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontal = makeCoordinator(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontal.boardHasMergeableMove)
        XCTAssertEqual(horizontal.boardHasMergeableMove, horizontal.currentRootState.boardHasMergeableMove)

        let vertical = makeCoordinator(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vertical.boardHasMergeableMove)
        XCTAssertEqual(vertical.boardHasMergeableMove, vertical.currentRootState.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let coordinator = makeCoordinator(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesCurrentRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let coordinator = makeCoordinator(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(coordinator.boardHasMergeableMove)
        XCTAssertEqual(coordinator.boardHasMergeableMove, coordinator.currentRootState.boardHasMergeableMove)
    }
}
