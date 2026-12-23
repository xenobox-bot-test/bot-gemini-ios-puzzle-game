import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardOccupancyFlagsTests: XCTestCase {
    private func makeViewModel(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: .fourByFour,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let viewModel = makeViewModel(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(viewModel.isBoardEmpty)
        XCTAssertFalse(viewModel.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(viewModel.isBoardEmpty)
        XCTAssertFalse(viewModel.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let viewModel = makeViewModel(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(viewModel.isBoardEmpty)
        XCTAssertTrue(viewModel.isBoardFull)
    }
}
#endif
