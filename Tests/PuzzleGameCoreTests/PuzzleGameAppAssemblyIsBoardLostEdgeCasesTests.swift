import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardLostEdgeCasesTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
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
            let playing = makeAssembly(cells: emptyCells, size: size)
            XCTAssertFalse(playing.isBoardLost)
            XCTAssertEqual(playing.isBoardLost, playing.gameViewModel.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeAssembly(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(won.isBoardLost)
            XCTAssertEqual(won.isBoardLost, won.gameViewModel.isBoardLost)

            let lost = makeAssembly(cells: makeLostCells(size: n), size: size, score: 512)
            XCTAssertTrue(lost.isBoardLost)
            XCTAssertEqual(lost.isBoardLost, lost.gameViewModel.isBoardLost)
        }
    }

    func testNoOpMovesAndUndoKeepAssemblyLostStateSynchronized() {
        let assembly = makeAssembly(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)

        for direction in [MoveDirection.left, .right, .up, .down] {
            assembly.gameViewModel.send(.move(direction))
            XCTAssertTrue(assembly.isBoardLost)
            XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
        }

        assembly.gameViewModel.send(.undo)
        XCTAssertTrue(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
    }

    func testSelectBoardSizeNewGameAndDailyChallengeResetLostStateOnAssembly() {
        let assembly = makeAssembly(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(assembly.isBoardLost)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)

        let second = makeAssembly(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(second.isBoardLost)

        second.gameViewModel.send(.startNewGame)
        XCTAssertFalse(second.isBoardLost)
        XCTAssertEqual(second.isBoardLost, second.gameViewModel.isBoardLost)

        let third = makeAssembly(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(third.isBoardLost)

        third.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(third.isBoardLost)
        XCTAssertEqual(third.isBoardLost, third.gameViewModel.isBoardLost)
    }
}
#endif
