import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardScoreTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testZeroScoreMatchesGameViewModel() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let assembly = makeAssembly(cells: cells, score: 0, bestScore: 100)

        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
        XCTAssertEqual(assembly.boardScore, 0)
    }

    func testPositiveScoreMatchesGameViewModel() {
        let cells = [
            [8, 4, 2, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 128)

        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
        XCTAssertEqual(assembly.boardScore, 128)
    }

    func testFiveByFiveBoardScoreMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 16
        let assembly = makeAssembly(cells: cells, size: .fiveByFive, score: 512)

        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
        XCTAssertEqual(assembly.boardScore, 512)
    }

    func testMergeMoveAndUndoUpdateAssemblyBoardScore() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertEqual(assembly.boardScore, 0)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardScore, 16)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardScore, 0)
        XCTAssertEqual(assembly.boardScore, assembly.gameViewModel.boardScore)
    }
}
#endif
