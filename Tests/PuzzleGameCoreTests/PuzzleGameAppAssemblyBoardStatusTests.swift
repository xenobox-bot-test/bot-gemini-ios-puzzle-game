import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardStatusTests: XCTestCase {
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

    func testPlayingStatusMatchesGameViewModel() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)

        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }

    func testWonStatusMatchesGameViewModel() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 2048)

        XCTAssertEqual(assembly.boardStatus, .won)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }

    func testLostStatusMatchesGameViewModel() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let assembly = makeAssembly(cells: cells, score: 500)

        XCTAssertEqual(assembly.boardStatus, .lost)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }

    func testWinMoveAndUndoUpdateAssemblyBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertEqual(assembly.boardStatus, .playing)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardStatus, .won)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardStatus, .playing)
        XCTAssertEqual(assembly.boardStatus, assembly.gameViewModel.boardStatus)
    }
}
#endif
