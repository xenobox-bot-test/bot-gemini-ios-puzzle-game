import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblyBoardFillRatioTests: XCTestCase {
    private func makeAssembly(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testEmptyBoardHasZeroFillRatio() {
        let assembly = makeAssembly(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardFillRatio, 0.0, accuracy: 0.0001)
    }

    func testPartiallyFilledBoardMatchesViewModelFillRatio() {
        let assembly = makeAssembly(cells: [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(assembly.boardFillRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(assembly.boardFillRatio, assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
    }

    func testFullBoardHasFillRatioOne() {
        let assembly = makeAssembly(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(assembly.boardFillRatio, 1.0, accuracy: 0.0001)
    }
}
#endif
