import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenIsBoardWonEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingVM, playingScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertFalse(playingScreen.isBoardWon)
            XCTAssertEqual(playingScreen.isBoardWon, playingVM.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonVM, wonScreen) = makePair(cells: wonCells, size: size, score: 4096)
            XCTAssertTrue(wonScreen.isBoardWon)
            XCTAssertEqual(wonScreen.isBoardWon, wonVM.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let (lostVM, lostScreen) = makePair(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lostScreen.isBoardWon)
            XCTAssertEqual(lostScreen.isBoardWon, lostVM.isBoardWon)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeScreenIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        XCTAssertFalse(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)

        viewModel.send(.undo)
        XCTAssertFalse(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(screen.isBoardWon)
        viewModel.send(.startNewGame)
        XCTAssertFalse(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToNotWon() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertTrue(screen.isBoardWon)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(screen.isBoardWon)
        XCTAssertEqual(screen.isBoardWon, viewModel.isBoardWon)
    }
}
#endif
