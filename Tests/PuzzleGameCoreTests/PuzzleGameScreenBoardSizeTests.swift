import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameScreenBoardSizeTests: XCTestCase {
    private func makePair(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> (PuzzleGameViewModel, PuzzleGameScreen) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let viewModel = PuzzleGameViewModel(
            coordinator: PuzzleGameCoordinator(
                store: store,
                defaultSize: size,
                generator: SeededGenerator(seed: seed)
            )
        )
        return (viewModel, PuzzleGameScreen(viewModel: viewModel))
    }

    func testFourByFourBoardSizeMatchesViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells)

        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
        XCTAssertEqual(screen.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let (viewModel, screen) = makePair(cells: cells, size: .fiveByFive)

        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
        XCTAssertEqual(screen.boardSize, 5)
    }

    func testSelectBoardSizeActionUpdatesScreenBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells)
        XCTAssertEqual(screen.boardSize, 4)

        viewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(screen.boardSize, 5)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)

        viewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(screen.boardSize, 4)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
    }

    func testStartDailyChallengeUpdatesScreenBoardSizeWhenSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (viewModel, screen) = makePair(cells: cells)
        XCTAssertEqual(screen.boardSize, 4)

        viewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive)
        XCTAssertEqual(screen.boardSize, 5)
        XCTAssertEqual(screen.boardSize, viewModel.boardSize)
    }
}
#endif
