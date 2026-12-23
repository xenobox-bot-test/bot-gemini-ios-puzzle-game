import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneSuggestedMoveScoreEdgeCasesTests: XCTestCase {
    private func makeAppAndScene(
        board: GameBoard,
        size: BoardSizeOption = .fourByFour,
        seed: UInt64 = 7
    ) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testTiedDirectionsAndMultiRowMergeScoresOnAppAndScene() {
        let tiedBoard = GameBoard(
            cells: [
                [4, 4, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (tiedApp, tiedScene) = makeAppAndScene(board: tiedBoard)
        XCTAssertEqual(tiedScene.mergeScore(for: .left), 8)
        XCTAssertEqual(tiedScene.mergeScore(for: .right), 8)
        XCTAssertEqual(tiedScene.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedScene.hasMergeableSuggestedMove)
        XCTAssertEqual(tiedApp.suggestedMoveMergeScore, 8)
        XCTAssertTrue(tiedApp.hasMergeableSuggestedMove)

        let multiRowBoard = GameBoard(
            cells: [
                [2, 2, 0, 0],
                [4, 4, 0, 0],
                [8, 8, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (multiApp, multiScene) = makeAppAndScene(board: multiRowBoard)
        XCTAssertEqual(multiScene.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiScene.hasMergeableSuggestedMove)
        XCTAssertEqual(multiApp.suggestedMoveMergeScore, 28)
        XCTAssertTrue(multiApp.hasMergeableSuggestedMove)
        XCTAssertTrue(multiScene.moveHintAccessibilityLabel.contains("+28 merge score"))
    }

    func testAllBoardSizeOptionsMatchSuggestedMoveMergeScoreOnAppAndScene() {
        for size in BoardSizeOption.allCases {
            var cells = Array(
                repeating: Array(repeating: 0, count: size.rawValue),
                count: size.rawValue
            )
            cells[0][0] = 2
            cells[0][1] = 2
            let (app, scene) = makeAppAndScene(board: GameBoard(cells: cells, score: 0), size: size)

            XCTAssertEqual(scene.suggestedMoveMergeScore, 4)
            XCTAssertTrue(scene.hasMergeableSuggestedMove)
            XCTAssertEqual(app.suggestedMoveMergeScore, 4)
            XCTAssertTrue(app.hasMergeableSuggestedMove)
            XCTAssertTrue(app.moveHintAccessibilityLabel.contains("+4 merge score"))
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
        let (app, scene) = makeAppAndScene(board: board)

        XCTAssertTrue(scene.isMoveHintVisible)
        app.assembly.toggleMoveHints()
        XCTAssertFalse(scene.isMoveHintVisible)
        XCTAssertFalse(app.isMoveHintVisible)
        XCTAssertEqual(scene.suggestedMoveMergeScore, 12)
        XCTAssertTrue(scene.hasMergeableSuggestedMove)
        XCTAssertEqual(app.suggestedMoveMergeScore, 12)
        XCTAssertTrue(app.hasMergeableSuggestedMove)
    }

    func testUndoRestoresSuggestedMoveMergeScoreOnAppAndScene() {
        let board = GameBoard(
            cells: [
                [4, 4, 2, 2],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ],
            score: 0
        )
        let (app, scene) = makeAppAndScene(board: board, seed: 42)
        let initialScore = scene.suggestedMoveMergeScore
        let initialFlag = scene.hasMergeableSuggestedMove

        scene.triggerSuggestedMove()
        XCTAssertEqual(app.assembly.gameViewModel.rootState.currentScore, 12)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.assembly.gameViewModel.rootState.currentScore, 0)
        XCTAssertEqual(scene.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(scene.hasMergeableSuggestedMove, initialFlag)
        XCTAssertEqual(app.suggestedMoveMergeScore, initialScore)
        XCTAssertEqual(app.hasMergeableSuggestedMove, initialFlag)
    }
}
#endif
