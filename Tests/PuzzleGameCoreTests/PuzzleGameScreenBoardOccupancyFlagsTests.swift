import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardOccupancyFlagsTests: XCTestCase {
    private func makeScreen(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameScreen {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
        return PuzzleGameScreen(viewModel: viewModel)
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let screen = makeScreen(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(screen.isBoardEmpty)
        XCTAssertFalse(screen.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let screen = makeScreen(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(screen.isBoardEmpty)
        XCTAssertFalse(screen.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let screen = makeScreen(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(screen.isBoardEmpty)
        XCTAssertTrue(screen.isBoardFull)
    }
}
#endif
