import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardAccessibilityDescriptionEdgeCasesTests: XCTestCase {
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
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let empty = makeAssembly(cells: emptyCells, size: size)
            XCTAssertEqual(empty.boardAccessibilityDescription, empty.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(empty.boardAccessibilityDescription.contains("\(n) by \(n) board, 0% full"))
            XCTAssertTrue(empty.boardAccessibilityDescription.contains("no merges available"))

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let single = makeAssembly(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(single.boardAccessibilityDescription, single.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(single.boardAccessibilityDescription.contains("\(expectedSingle)% full"))
            XCTAssertTrue(single.boardAccessibilityDescription.contains("highest tile 2"))

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let full = makeAssembly(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(full.boardAccessibilityDescription, full.gameViewModel.boardAccessibilityDescription)
            XCTAssertTrue(full.boardAccessibilityDescription.contains("100% full"))
            XCTAssertTrue(full.boardAccessibilityDescription.contains("merge available"))
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAccessibilityDescriptionSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let assembly = makeAssembly(cells: cells)
        let initialDescription = assembly.boardAccessibilityDescription

        XCTAssertEqual(initialDescription, assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertTrue(initialDescription.contains("25% full"))
        XCTAssertTrue(initialDescription.contains("merge available"))

        assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(assembly.boardAccessibilityDescription, assembly.gameViewModel.boardAccessibilityDescription)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.boardAccessibilityDescription, initialDescription)
        XCTAssertEqual(assembly.boardAccessibilityDescription, assembly.gameViewModel.boardAccessibilityDescription)

        assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(assembly.boardAccessibilityDescription, assembly.gameViewModel.boardAccessibilityDescription)
        XCTAssertTrue(assembly.boardAccessibilityDescription.contains("4 by 4 board"))
    }
}
#endif
