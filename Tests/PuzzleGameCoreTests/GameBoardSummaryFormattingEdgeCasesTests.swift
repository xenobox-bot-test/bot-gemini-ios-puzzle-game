import XCTest
@testable import PuzzleGameCore

final class GameBoardSummaryFormattingEdgeCasesTests: XCTestCase {
    func testFillPercentageRoundingBoundaries() {
        let cases: [(Double, Int)] = [
            (0.0, 0),
            (0.004, 0),
            (0.005, 1),
            (0.494, 49),
            (0.495, 50),
            (0.995, 100),
            (1.0, 100)
        ]

        for (ratio, expected) in cases {
            let summary = GameBoardSummary(
                size: 4,
                totalCells: 16,
                occupiedCells: 0,
                emptyCells: 16,
                fillRatio: ratio,
                highestTile: 0,
                score: 0,
                status: .playing,
                hasMergeableMove: false
            )
            XCTAssertEqual(summary.fillPercentage, expected)
        }
    }

    func testAccessibilityDescriptionForEmptyAndFullFiveByFiveBoards() {
        let emptyFive = GameBoard(size: 5)
        XCTAssertEqual(
            GameBoardSummary.from(board: emptyFive).accessibilityDescription,
            "5 by 5 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )

        let fullFive = GameBoard(
            cells: [
                [2, 4, 2, 4, 2],
                [4, 2, 4, 2, 4],
                [2, 4, 2, 4, 2],
                [4, 2, 4, 2, 4],
                [2, 4, 2, 8, 8]
            ],
            score: 500
        )
        XCTAssertEqual(
            GameBoardSummary.from(board: fullFive).accessibilityDescription,
            "5 by 5 board, 100% full, highest tile 8, score 500, playing, merge available"
        )
    }

    func testAccessibilityDescriptionMatchesCoordinatorLifecycle() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: 0))

        let coordinator = PuzzleGameCoordinator(
            store: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: 11)
        )
        let before = coordinator.currentBoardSummary.accessibilityDescription
        XCTAssertEqual(
            before,
            "4 by 4 board, 13% full, highest tile 2, score 0, playing, merge available"
        )

        _ = coordinator.submit(.left)
        XCTAssertTrue(coordinator.currentBoardSummary.accessibilityDescription.contains("score 4"))

        XCTAssertTrue(coordinator.undo())
        XCTAssertEqual(coordinator.currentBoardSummary.accessibilityDescription, before)
    }
}
