import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelIsBoardLostEdgeCasesTests: XCTestCase {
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
            let playing = makeViewModel(cells: emptyCells, size: size)
            XCTAssertFalse(playing.isBoardLost)
            XCTAssertEqual(playing.isBoardLost, playing.rootState.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeViewModel(cells: wonCells, size: size, score: 4096)
            XCTAssertFalse(won.isBoardLost)
            XCTAssertEqual(won.isBoardLost, won.rootState.isBoardLost)

            let lost = makeViewModel(cells: makeLostCells(size: n), size: size, score: 512)
            XCTAssertTrue(lost.isBoardLost)
            XCTAssertEqual(lost.isBoardLost, lost.rootState.isBoardLost)
        }
    }

    func testNoOpMovesAndUndoKeepLostStateSynchronized() {
        let viewModel = makeViewModel(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(viewModel.isBoardLost)
        XCTAssertEqual(viewModel.isBoardLost, viewModel.rootState.isBoardLost)

        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
            XCTAssertTrue(viewModel.isBoardLost)
            XCTAssertEqual(viewModel.isBoardLost, viewModel.rootState.isBoardLost)
        }

        viewModel.send(.undo)
        XCTAssertTrue(viewModel.isBoardLost)
        XCTAssertEqual(viewModel.isBoardLost, viewModel.rootState.isBoardLost)
    }

    func testSelectBoardSizeNewGameAndDailyChallengeResetLostState() {
        let viewModel = makeViewModel(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(viewModel.isBoardLost)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(viewModel.isBoardLost)
        XCTAssertEqual(viewModel.isBoardLost, viewModel.rootState.isBoardLost)

        let second = makeViewModel(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(second.isBoardLost)

        second.send(.startNewGame)
        XCTAssertFalse(second.isBoardLost)
        XCTAssertEqual(second.isBoardLost, second.rootState.isBoardLost)

        let third = makeViewModel(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(third.isBoardLost)

        third.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(third.isBoardLost)
        XCTAssertEqual(third.isBoardLost, third.rootState.isBoardLost)
    }
}
#endif
