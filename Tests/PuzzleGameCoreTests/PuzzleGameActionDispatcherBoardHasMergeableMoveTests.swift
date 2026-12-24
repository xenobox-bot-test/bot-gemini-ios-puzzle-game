import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardHasMergeableMoveTests: XCTestCase {
    private func makeDispatcher(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameActionDispatcher {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameActionDispatcher(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardReportsNoMergeableMove() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let horizontal = makeDispatcher(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(horizontal.boardHasMergeableMove)
        XCTAssertEqual(horizontal.boardHasMergeableMove, horizontal.coordinator.boardHasMergeableMove)

        let vertical = makeDispatcher(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vertical.boardHasMergeableMove)
        XCTAssertEqual(vertical.boardHasMergeableMove, vertical.coordinator.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesCoordinator() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(dispatcher.boardHasMergeableMove)
        XCTAssertEqual(dispatcher.boardHasMergeableMove, dispatcher.coordinator.boardHasMergeableMove)
    }
}
