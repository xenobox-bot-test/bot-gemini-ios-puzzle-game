import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardSizeEdgeCasesTests: XCTestCase {
    private func makeAssembly(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 19
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardSize, n)
            XCTAssertEqual(empty.boardSize, empty.gameViewModel.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeAssembly(cells: singleCells, size: size)
            XCTAssertEqual(single.boardSize, n)
            XCTAssertEqual(single.boardSize, single.gameViewModel.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeAssembly(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardSize, n)
            XCTAssertEqual(full.boardSize, full.gameViewModel.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)
        let initialSize = assembly.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(initialSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardSize, 4)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardSize, initialSize)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardSize, 4)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
    }

    func testSelectBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let assembly = makeAssembly(cells: cells, size: .fourByFour)
        XCTAssertEqual(assembly.boardSize, 4)

        assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(assembly.boardSize, 5)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(assembly.boardSize, 5)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)

        assembly.gameViewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(assembly.boardSize, 4)
        XCTAssertEqual(assembly.boardSize, assembly.gameViewModel.boardSize)
    }
}
#endif
