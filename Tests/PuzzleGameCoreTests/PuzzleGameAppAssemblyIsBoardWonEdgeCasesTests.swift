import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardWonEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeAssembly(cells: emptyCells, size: size)
            XCTAssertFalse(playing.isBoardWon)
            XCTAssertEqual(playing.isBoardWon, playing.gameViewModel.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeAssembly(cells: wonCells, size: size, score: 2048)
            XCTAssertTrue(won.isBoardWon)
            XCTAssertEqual(won.isBoardWon, won.gameViewModel.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeAssembly(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardWon)
            XCTAssertEqual(lost.isBoardWon, lost.gameViewModel.isBoardWon)
        }
    }

    func testWinMoveUndoAndNewGameSynchronizeAssemblyIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.send(.undo)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToNotWon() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertTrue(assembly.isBoardWon)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }
}
#endif
