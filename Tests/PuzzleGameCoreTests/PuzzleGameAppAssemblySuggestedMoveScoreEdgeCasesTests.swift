import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAssemblySuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeAssembly(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> PuzzleGameAppAssembly {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        return PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
    }

    func testTiedDirectionsAndMultiRowMergeScoresOnAssembly() {
        let tiedBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let tiedAssembly = makeAssembly(board: tiedBoard)
        XCTAssertEqual(tiedAssembly.mergeScore(for: .left), 8)
        XCTAssertEqual(tiedAssembly.mergeScore(for: .right), 8)
        XCTAssertEqual(tiedAssembly.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedAssembly.hasMergeableSuggestedMove)

        let multiRowBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let multiAssembly = makeAssembly(board: multiRowBoard)
        XCTAssertEqual(multiAssembly.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiAssembly.hasMergeableSuggestedMove)
        XCTAssertTrue(multiAssembly.moveHintAccessibilityLabel.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreOnAssembly() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let assembly = makeAssembly(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(assembly.suggestedMoveMergeScore, 4)
            XCTAssertTrue(assembly.hasMergeableSuggestedMove)
            XCTAssertTrue(assembly.moveHintAccessibilityLabel.contains("+4 merge score"))
        }
    }

    func testSuggestedMoveMergeScoreRemainsAccurateWhenMoveHintsHidden() {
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

        XCTAssertTrue(assembly.isMoveHintVisible)
        assembly.toggleMoveHints()
        XCTAssertFalse(assembly.isMoveHintVisible)
        XCTAssertEqual(assembly.suggestedMoveMergeScore, 12)
        XCTAssertTrue(assembly.hasMergeableSuggestedMove)
    }

    func testUndoRestoresSuggestedMoveMergeScoreOnAssembly() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let assembly = makeAssembly(board: board, seed: 42)
        let initialScore = assembly.suggestedMoveMergeScore
        let initialFlag = assembly.hasMergeableSuggestedMove

        assembly.triggerSuggestedMove()
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 12)

        assembly.gameViewModel.send(.undo)
        XCTAssertEqual(assembly.gameViewModel.rootState.currentScore, 0)
        XCTAssertEqual(assembly.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(assembly.hasMergeableSuggestedMove, initialFlag)
    }
}
#endif
