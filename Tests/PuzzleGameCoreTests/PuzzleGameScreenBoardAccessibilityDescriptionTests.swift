import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardAccessibilityDescriptionTests: XCTestCase {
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

    func testEmptyBoardAccessibilityDescriptionMatchesViewModel() {
        let (viewModel, screen) = makePair(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            screen.boardAccessibilityDescription,
            "4 by 4 board, 0% full, highest tile 0, score 0, playing, no merges available"
        )
    }

    func testMergeableBoardAccessibilityDescriptionIncludesMergeAvailable() {
        let (viewModel, screen) = makePair(cells: [
            [2, 2, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)

        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            screen.boardAccessibilityDescription,
            "4 by 4 board, 25% full, highest tile 8, score 32, playing, merge available"
        )
    }

    func testFullLockedBoardAccessibilityDescriptionReportsLostAndNoMerges() {
        let (viewModel, screen) = makePair(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            screen.boardAccessibilityDescription,
            "4 by 4 board, 100% full, highest tile 4, score 300, lost, no merges available"
        )
    }

    func testFiveByFiveBoardAccessibilityDescriptionMatchesViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let (viewModel, screen) = makePair(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(screen.boardAccessibilityDescription, viewModel.boardAccessibilityDescription)
        XCTAssertEqual(
            screen.boardAccessibilityDescription,
            "5 by 5 board, 8% full, highest tile 4, score 16, playing, no merges available"
        )
    }
}
#endif
