import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardStatusEdgeCasesTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeViewModel(cells: emptyCells, size: size)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.rootState.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeViewModel(cells: wonCells, size: size, score: 4096)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.rootState.boardStatus)

            var lostCells = emptyCells
            for row in 0..<n {
                for col in 0..<n {
                    lostCells[row][col] = (row + col).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeViewModel(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.rootState.boardStatus)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardStatus, .won)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)

        viewModel.send(.undo)
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)

        viewModel.send(.move(.left))
        XCTAssertEqual(viewModel.boardStatus, .won)
        viewModel.send(.startNewGame)
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStatusToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let viewModel = makeViewModel(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertEqual(viewModel.boardStatus, .won)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(viewModel.boardStatus, .playing)
        XCTAssertEqual(viewModel.boardStatus, viewModel.rootState.boardStatus)
    }
}
#endif
