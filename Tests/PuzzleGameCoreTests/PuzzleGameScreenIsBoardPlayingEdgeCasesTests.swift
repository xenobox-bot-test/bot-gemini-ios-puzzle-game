import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenIsBoardPlayingEdgeCasesTests: XCTestCase {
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
            XCTAssertTrue(playingScreen.isBoardPlaying)
            XCTAssertEqual(playingScreen.isBoardPlaying, playingVM.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonVM, wonScreen) = makePair(cells: wonCells, size: size, score: 4096)
            XCTAssertFalse(wonScreen.isBoardPlaying)
            XCTAssertEqual(wonScreen.isBoardPlaying, wonVM.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let (lostVM, lostScreen) = makePair(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lostScreen.isBoardPlaying)
            XCTAssertEqual(lostScreen.isBoardPlaying, lostVM.isBoardPlaying)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeScreenIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (viewModel, screen) = makePair(cells: cells, score: 0)
        XCTAssertTrue(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)

        viewModel.send(.move(.left))
        XCTAssertFalse(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)

        viewModel.send(.undo)
        XCTAssertTrue(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)

        viewModel.send(.move(.left))
        XCTAssertFalse(screen.isBoardPlaying)
        viewModel.send(.startNewGame)
        XCTAssertTrue(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToPlaying() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let (viewModel, screen) = makePair(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertFalse(screen.isBoardPlaying)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertTrue(screen.isBoardPlaying)
        XCTAssertEqual(screen.isBoardPlaying, viewModel.isBoardPlaying)
    }
}
#endif
