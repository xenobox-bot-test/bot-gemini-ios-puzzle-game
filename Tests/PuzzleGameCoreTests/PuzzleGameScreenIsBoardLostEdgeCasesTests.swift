import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenIsBoardLostEdgeCasesTests: XCTestCase {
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

    private func makeLostCells(size: Int) -> [[Int]] {
        (0..<size).map { r in
            (0..<size).map { c in
                (r + c).isMultiple(of: 2) ? 2 : 4
            }
        }
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingVM, playingScreen) = makePair(cells: emptyCells, size: size)
            XCTAssertFalse(playingScreen.isBoardLost)
            XCTAssertEqual(playingScreen.isBoardLost, playingVM.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonVM, wonScreen) = makePair(cells: wonCells, size: size, score: 4096)
            XCTAssertFalse(wonScreen.isBoardLost)
            XCTAssertEqual(wonScreen.isBoardLost, wonVM.isBoardLost)

            let (lostVM, lostScreen) = makePair(cells: makeLostCells(size: n), size: size, score: 512)
            XCTAssertTrue(lostScreen.isBoardLost)
            XCTAssertEqual(lostScreen.isBoardLost, lostVM.isBoardLost)
        }
    }

    func testNoOpMovesAndUndoKeepScreenLostStateSynchronized() {
        let (viewModel, screen) = makePair(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)

        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
            XCTAssertTrue(screen.isBoardLost)
            XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
        }

        viewModel.send(.undo)
        XCTAssertTrue(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)
    }

    func testSelectBoardSizeNewGameAndDailyChallengeResetLostStateOnScreen() {
        let (viewModel, screen) = makePair(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(screen.isBoardLost)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(screen.isBoardLost)
        XCTAssertEqual(screen.isBoardLost, viewModel.isBoardLost)

        let (secondVM, secondScreen) = makePair(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(secondScreen.isBoardLost)

        secondVM.send(.startNewGame)
        XCTAssertFalse(secondScreen.isBoardLost)
        XCTAssertEqual(secondScreen.isBoardLost, secondVM.isBoardLost)

        let (thirdVM, thirdScreen) = makePair(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(thirdScreen.isBoardLost)

        thirdVM.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(thirdScreen.isBoardLost)
        XCTAssertEqual(thirdScreen.isBoardLost, thirdVM.isBoardLost)
    }
}
#endif
