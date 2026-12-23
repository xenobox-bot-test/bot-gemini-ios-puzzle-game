import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardOccupancyFlagsTests: XCTestCase {
    private func makeAssembly(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardReportsIsBoardEmptyTrueAndIsBoardFullFalse() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertTrue(assembly.isBoardEmpty)
        XCTAssertFalse(assembly.isBoardFull)
    }

    func testPartiallyFilledBoardReportsNeitherEmptyNorFull() {
        let assembly = makeAssembly(cells: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(assembly.isBoardEmpty)
        XCTAssertFalse(assembly.isBoardFull)
    }

    func testFullBoardReportsIsBoardEmptyFalseAndIsBoardFullTrue() {
        let assembly = makeAssembly(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertFalse(assembly.isBoardEmpty)
        XCTAssertTrue(assembly.isBoardFull)
    }
}
#endif
