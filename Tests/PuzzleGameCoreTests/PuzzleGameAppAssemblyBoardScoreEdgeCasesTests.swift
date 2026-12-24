import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardScoreEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let zero = makeAssembly(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zero.boardScore, 0)
            XCTAssertEqual(zero.boardScore, zero.gameViewModel.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let scored = makeAssembly(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scored.boardScore, 2048)
            XCTAssertEqual(scored.boardScore, scored.gameViewModel.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAssemblyBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        let initialScore = assembly.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(initialScore, assembly.gameViewModel.boardScore)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardScore, 16)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardScore, initialScore)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardScore, 0)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
    }

    func testSelectBoardSizeAndDailyChallengeResetAssemblyBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(assembly.boardScore, 512)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(assembly.boardScore, 0)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(assembly.boardScore, 0)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
    }
}
#endif
