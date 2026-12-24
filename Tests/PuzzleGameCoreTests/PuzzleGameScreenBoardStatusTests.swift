import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardStatusTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testPlayingStatusMatchesViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells)

        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
        XCTAssertEqual(screen.boardStatus, .playing)
    }

    func testWonStatusMatchesViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let (viewModel, screen) = makePair(cells: cells, score: 4096)

        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
        XCTAssertEqual(screen.boardStatus, .won)
    }

    func testLostStatusMatchesViewModel() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 512)

        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
        XCTAssertEqual(screen.boardStatus, .lost)
    }

    func testMergeToWinAndUndoUpdateScreenBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        XCTAssertEqual(screen.boardStatus, .playing)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardStatus, .won)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
    }
}
#endif
