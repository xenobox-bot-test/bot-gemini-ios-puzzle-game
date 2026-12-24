import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardLostTests: XCTestCase {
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

        XCTAssertFalse(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 2048)

        XCTAssertFalse(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
    }

    func testLostBoardReportsTrue() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let assembly = makeAssembly(cells: cells, score: 500)

        XCTAssertTrue(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
    }

    func testStartNewGameResetsLostStateOnAssembly() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let assembly = makeAssembly(cells: cells, score: 500)
        XCTAssertTrue(assembly.isBoardLost)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(assembly.isBoardLost)
        XCTAssertEqual(assembly.isBoardLost, assembly.gameViewModel.isBoardLost)
    }
}
#endif
