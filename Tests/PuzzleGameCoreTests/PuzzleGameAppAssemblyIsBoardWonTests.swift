import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardWonTests: XCTestCase {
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

    func testPlayingBoardReportsFalse() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)

        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 2048)

        XCTAssertTrue(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let assembly = makeAssembly(cells: cells, score: 500)

        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }

    func testWinMoveUndoAndStartNewGameUpdateAssemblyIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertFalse(assembly.isBoardWon)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.send(.undo)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(assembly.isBoardWon)
        assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(assembly.isBoardWon)
        XCTAssertEqual(assembly.isBoardWon, assembly.gameViewModel.isBoardWon)
    }
}
#endif
