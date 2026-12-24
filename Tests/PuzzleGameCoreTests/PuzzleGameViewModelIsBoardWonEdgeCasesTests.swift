import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelIsBoardWonEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeViewModel(cells: emptyCells, size: size)
            XCTAssertFalse(playing.isBoardWon)
            XCTAssertEqual(playing.isBoardWon, playing.rootState.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeViewModel(cells: wonCells, size: size, score: 4096)
            XCTAssertTrue(won.isBoardWon)
            XCTAssertEqual(won.isBoardWon, won.rootState.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeViewModel(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardWon)
            XCTAssertEqual(lost.isBoardWon, lost.rootState.isBoardWon)
        }
    }

    func testMergeToWinUndoAndNewGameSynchronizeIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let viewModel = makeViewModel(cells: cells, score: 0)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.send(.undo)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.send(.move(.left))
        XCTAssertTrue(viewModel.isBoardWon)
        viewModel.send(.startNewGame)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToNotWon() {
        var cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        cells[0][0] = 2048
        let viewModel = makeViewModel(cells: cells, size: .fourByFour, score: 4096)
        XCTAssertTrue(viewModel.isBoardWon)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(viewModel.isBoardWon)
        XCTAssertEqual(viewModel.isBoardWon, viewModel.rootState.isBoardWon)
    }
}
#endif
