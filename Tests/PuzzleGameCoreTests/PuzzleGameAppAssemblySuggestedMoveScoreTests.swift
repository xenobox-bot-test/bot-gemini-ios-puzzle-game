import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblySuggestedMoveScoreTests: XCTestCase {
    private func makeAssembly(board: GameBoard, seed: UInt64 = 7) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testSuggestedMoveMergeScoreOnMergeableBoard() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let assembly = makeAssembly(board: board)

        XCTAssertEqual(assembly.suggestedMoveMergeScore, 12)
        XCTAssertTrue(assembly.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnSlideOnlyBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let assembly = makeAssembly(board: board)

        XCTAssertEqual(assembly.suggestedMoveMergeScore, 0)
        XCTAssertFalse(assembly.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreOnDeadlockedBoardIsZero() {
        let board = GameBoard(
            cells: [
                [2, 4, 2, 4],
                [4, 2, 4, 2],
                [2, 4, 2, 4],
                [4, 2, 4, 2]
            ],
            score: 200
        )
        let assembly = makeAssembly(board: board)

        XCTAssertEqual(assembly.suggestedMoveMergeScore, 0)
        XCTAssertFalse(assembly.hasMergeableSuggestedMove)
    }

    func testSuggestedMoveMergeScoreUpdatesAfterTriggerSuggestedMove() {
        let board = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let assembly = makeAssembly(board: board, seed: 19)

        XCTAssertEqual(assembly.suggestedMoveMergeScore, 4)
        XCTAssertTrue(assembly.hasMergeableSuggestedMove)

        assembly.triggerSuggestedMove()

        XCTAssertEqual(assembly.suggestedMoveMergeScore, assembly.gameViewModel.suggestedMoveMergeScore)
        XCTAssertEqual(assembly.hasMergeableSuggestedMove, assembly.gameViewModel.hasMergeableSuggestedMove)
    }
}
#endif
