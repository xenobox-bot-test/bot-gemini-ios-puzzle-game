import XCTest
@testable import PuzzleGameCore

final class PuzzleGameActionDispatcherBoardAccessibilityDescriptionTests: XCTestCase {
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

    func testEmptyBoardAccessibilityDescriptionMatchesCoordinator() {
        let dispatcher = makeDispatcher(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertEqual(
            dispatcher.boardAccessibilityDescription,
            "4 by 4 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )
    }

    func testMergeableBoardAccessibilityDescriptionIncludesMergeAvailable() {
        let dispatcher = makeDispatcher(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)

        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertEqual(
            dispatcher.boardAccessibilityDescription,
            "4 by 4 board, 25% full, highest tile 8, score 32, playing, merge available"
        )
    }

    func testFullLockedBoardAccessibilityDescriptionReportsLostAndNoMerges() {
        let dispatcher = makeDispatcher(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertEqual(
            dispatcher.boardAccessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 300, lost, no merges available"
        )
    }

    func testFiveByFiveBoardAccessibilityDescriptionMatchesCoordinator() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let dispatcher = makeDispatcher(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(dispatcher.boardAccessibilityDescription, dispatcher.coordinator.boardAccessibilityDescription)
        XCTAssertEqual(
            dispatcher.boardAccessibilityDescription,
            "5 by 5 board, 8% full, highest tile 4, score 16, playing, no merges available"
        )
    }
}
