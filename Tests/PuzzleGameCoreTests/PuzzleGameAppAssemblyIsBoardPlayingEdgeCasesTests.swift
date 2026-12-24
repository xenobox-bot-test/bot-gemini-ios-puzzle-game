import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardPlayingEdgeCasesTests: XCTestCase {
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
            XCTAssertTrue(playing.isBoardPlaying)
            XCTAssertEqual(playing.isBoardPlaying, playing.gameViewModel.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeAssembly(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(won.isBoardPlaying)
            XCTAssertEqual(won.isBoardPlaying, won.gameViewModel.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let lost = makeAssembly(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lost.isBoardPlaying)
            XCTAssertEqual(lost.isBoardPlaying, lost.gameViewModel.isBoardPlaying)
        }
    }

    func testWinMoveUndoAndNewGameSynchronizeAssemblyIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertFalse(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)

        assembly.gameViewModel.send(.undo)
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToPlaying() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertFalse(assembly.isBoardPlaying)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }
}
#endif
