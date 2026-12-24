import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameViewModelBoardSizeTests: XCTestCase {
    private func makeViewModel(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameViewModel {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
    }

    func testFourByFourBoardSizeMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)

        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
        XCTAssertEqual(viewModel.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesRootState() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let viewModel = makeViewModel(cells: cells, size: .fiveByFive)

        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
        XCTAssertEqual(viewModel.boardSize, 5)
    }

    func testSelectBoardSizeActionUpdatesBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)
        XCTAssertEqual(viewModel.boardSize, 4)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(viewModel.boardSize, 5)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(viewModel.boardSize, 4)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
    }

    func testStartDailyChallengeUpdatesBoardSizeWhenSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let viewModel = makeViewModel(cells: cells)
        XCTAssertEqual(viewModel.boardSize, 4)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive)
        XCTAssertEqual(viewModel.boardSize, 5)
        XCTAssertEqual(viewModel.boardSize, viewModel.rootState.boardSize)
    }
}
#endif
