import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardSizeTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testFourByFourBoardSizeMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let assembly = makeAssembly(cells: cells)

        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
        XCTAssertEqual(assembly.boardSize, 4)
    }

    func testFiveByFiveBoardSizeMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let assembly = makeAssembly(cells: cells, size: .fiveByFive)

        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
        XCTAssertEqual(assembly.boardSize, 5)
    }

    func testSelectBoardSizeUpdatesAssemblyBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let assembly = makeAssembly(cells: cells)
        XCTAssertEqual(assembly.boardSize, 4)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(assembly.boardSize, 5)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(assembly.boardSize, 4)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
    }

    func testStartDailyChallengeUpdatesAssemblyBoardSizeWhenSpecified() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let assembly = makeAssembly(cells: cells)
        XCTAssertEqual(assembly.boardSize, 4)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: .fiveByFive)
        XCTAssertEqual(assembly.boardSize, 5)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
    }
}
#endif
