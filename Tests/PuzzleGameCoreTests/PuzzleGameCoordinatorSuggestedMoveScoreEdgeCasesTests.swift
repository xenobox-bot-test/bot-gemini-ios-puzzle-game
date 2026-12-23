import XCTest
@testable import PuzzleGameCore

final class PuzzleGameCoordinatorSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeCoordinator(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> PuzzleGameCoordinator {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameCoordinator(
            store: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testTiedDirectionsReturnConsistentSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let coordinator = makeCoordinator(board: board)

        XCTAssertEqual(coordinator.mergeScore(for: .left), 8)
        XCTAssertEqual(coordinator.mergeScore(for: .right), 8)
        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 8)
        XCTAssertTrue(coordinator.hasMergeableSuggestedMove)
    }

    func testMultiRowMergeAccumulatesSuggestedMoveMergeScore() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let coordinator = makeCoordinator(board: board)

        XCTAssertEqual(coordinator.suggestedMoveMergeScore, 28)
        XCTAssertTrue(coordinator.hasMergeableSuggestedMove)
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScore() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let coordinator = makeCoordinator(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(coordinator.suggestedMoveMergeScore, 4)
            XCTAssertTrue(coordinator.hasMergeableSuggestedMove)
        }
    }

    func testUndoRestoresSuggestedMoveMergeScoreAndFlag() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let coordinator = makeCoordinator(board: board, seed: 42)
        let initialScore = coordinator.suggestedMoveMergeScore
        let initialFlag = coordinator.hasMergeableSuggestedMove

        XCTAssertEqual(initialScore, 12)
        XCTAssertTrue(initialFlag)

        if let direction = coordinator.suggestedMoveDirection {
            coordinator.submit(direction)
        }
        XCTAssertEqual(coordinator.currentSession.currentScore, 12)

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.currentSession.currentScore, 0)
        XCTAssertEqual(coordinator.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(coordinator.hasMergeableSuggestedMove, initialFlag)
    }
}
