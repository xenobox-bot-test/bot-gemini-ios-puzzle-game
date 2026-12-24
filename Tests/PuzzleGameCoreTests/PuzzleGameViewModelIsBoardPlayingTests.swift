import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelIsBoardPlayingTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testPlayingBoardReportsTrue() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)

        XCTAssertTrue(viewModel.isBoardPlaying)
        XCTAssertEqual(viewModel.isBoardPlaying, viewModel.rootState.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let viewModel = makeViewModel(cells: cells, score: 4096)

        XCTAssertFalse(viewModel.isBoardPlaying)
        XCTAssertEqual(viewModel.isBoardPlaying, viewModel.rootState.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let viewModel = makeViewModel(cells: cells, score: 512)

        XCTAssertFalse(viewModel.isBoardPlaying)
        XCTAssertEqual(viewModel.isBoardPlaying, viewModel.rootState.isBoardPlaying)
    }

    func testMergeToWinAndUndoUpdateIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertTrue(viewModel.isBoardPlaying)

        viewModel.send(.move(.left))
        XCTAssertFalse(viewModel.isBoardPlaying)
        XCTAssertEqual(viewModel.isBoardPlaying, viewModel.rootState.isBoardPlaying)

        viewModel.send(.undo)
        XCTAssertTrue(viewModel.isBoardPlaying)
        XCTAssertEqual(viewModel.isBoardPlaying, viewModel.rootState.isBoardPlaying)
    }
}
#endif
