import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardStatusEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let playing = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(playing.boardStatus, .playing)
            XCTAssertEqual(playing.boardStatus, playing.gameViewModel.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let won = makeAssembly(cells: wonCells, size: size, score: 2048)
            XCTAssertEqual(won.boardStatus, .won)
            XCTAssertEqual(won.boardStatus, won.gameViewModel.boardStatus)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let lost = makeAssembly(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lost.boardStatus, .lost)
            XCTAssertEqual(lost.boardStatus, lost.gameViewModel.boardStatus)
        }
    }

    func testWinMoveUndoAndNewGamePreserveAssemblyBoardStatusSynchronization() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardStatus, .won)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }

    func testSelectBoardSizeAndDailyChallengeResetAssemblyBoardStatusToPlaying() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertEqual(assembly.boardStatus, .won)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }
}
#endif
