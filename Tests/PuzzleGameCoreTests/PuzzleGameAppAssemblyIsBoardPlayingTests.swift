import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyIsBoardPlayingTests: XCTestCase {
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

    func testPlayingBoardReportsTrue() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)

        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 2048)

        XCTAssertFalse(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let assembly = makeAssembly(cells: cells, score: 500)

        XCTAssertFalse(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }

    func testWinMoveAndUndoUpdateAssemblyIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells, score: 0)
        XCTAssertTrue(assembly.isBoardPlaying)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertFalse(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)

        assembly.gameViewModel.send(.undo)
        XCTAssertTrue(assembly.isBoardPlaying)
        XCTAssertEqual(assembly.isBoardPlaying, assembly.gameViewModel.isBoardPlaying)
    }
}
#endif
