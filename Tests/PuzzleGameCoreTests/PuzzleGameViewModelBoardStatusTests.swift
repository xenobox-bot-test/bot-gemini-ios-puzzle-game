import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardStatusTests: XCTestCase {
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

    func testPlayingStatusMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)

        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
        XCTAssertEqual(viewModel.boardStatus, .playing)
    }

    func testWonStatusMatchesRootState() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let viewModel = makeViewModel(cells: cells, score: 4096)

        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
        XCTAssertEqual(viewModel.boardStatus, .won)
    }

    func testLostStatusMatchesRootState() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let viewModel = makeViewModel(cells: cells, score: 512)

        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
        XCTAssertEqual(viewModel.boardStatus, .lost)
    }

    func testMergeToWinAndUndoUpdateBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertEqual(viewModel.boardStatus, .playing)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardStatus, .won)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
    }
}
#endif
