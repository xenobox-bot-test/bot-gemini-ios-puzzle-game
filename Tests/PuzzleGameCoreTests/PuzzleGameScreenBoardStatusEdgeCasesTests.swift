import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardStatusEdgeCasesTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingVM, playingScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertEqual(playingScreen.boardStatus, .playing)
            XCTAssertEqual(playingScreen.boardStatus, playingVM.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonVM, wonScreen) = makePair(cells: wonCells, size: size, score: 4096)
            XCTAssertEqual(wonScreen.boardStatus, .won)
            XCTAssertEqual(wonScreen.boardStatus, wonVM.boardStatus)

            var lostCells = emptyCells
            for row in 0..<n {
                for col in 0..<n {
                    lostCells[row][col] = (row + col).isMultiple(of: 2) ? 2 : 4
                }
            }
            let (lostVM, lostScreen) = makePair(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lostScreen.boardStatus, .lost)
            XCTAssertEqual(lostScreen.boardStatus, lostVM.boardStatus)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeScreenBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardStatus, .won)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)

        viewModel.send(.undo)
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)

        viewModel.send(.move(.left))
        XCTAssertEqual(screen.boardStatus, .won)
        viewModel.send(.startNewGame)
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStatusToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertEqual(screen.boardStatus, .won)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(screen.boardStatus, .playing)
        XCTAssertEqual(screen.boardStatus, viewModel.boardStatus)
    }
}
#endif
