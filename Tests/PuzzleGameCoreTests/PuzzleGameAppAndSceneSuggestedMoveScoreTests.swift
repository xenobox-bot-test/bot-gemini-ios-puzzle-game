import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneSuggestedMoveScoreTests: XCTestCase {
    private func makeAppAndScene(board: GameBoard, seed: UInt64 = 7) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: board, bestScore: board.score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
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
        let (app, scene) = makeAppAndScene(board: board)

        XCTAssertEqual(scene.suggestedMoveMergeScore, 12)
        XCTAssertTrue(scene.hasMergeableSuggestedMove)
        XCTAssertEqual(app.suggestedMoveMergeScore, 12)
        XCTAssertTrue(app.hasMergeableSuggestedMove)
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
        let (app, scene) = makeAppAndScene(board: board)

        XCTAssertEqual(scene.suggestedMoveMergeScore, 0)
        XCTAssertFalse(scene.hasMergeableSuggestedMove)
        XCTAssertEqual(app.suggestedMoveMergeScore, 0)
        XCTAssertFalse(app.hasMergeableSuggestedMove)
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
        let (app, scene) = makeAppAndScene(board: board)

        XCTAssertEqual(scene.suggestedMoveMergeScore, 0)
        XCTAssertFalse(scene.hasMergeableSuggestedMove)
        XCTAssertEqual(app.suggestedMoveMergeScore, 0)
        XCTAssertFalse(app.hasMergeableSuggestedMove)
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
        let (app, scene) = makeAppAndScene(board: board, seed: 19)

        XCTAssertEqual(scene.suggestedMoveMergeScore, 4)
        XCTAssertTrue(scene.hasMergeableSuggestedMove)

        scene.triggerSuggestedMove()

        XCTAssertEqual(scene.suggestedMoveMergeScore, app.assembly.gameViewModel.suggestedMoveMergeScore)
        XCTAssertEqual(scene.hasMergeableSuggestedMove, app.assembly.gameViewModel.hasMergeableSuggestedMove)
        XCTAssertEqual(app.suggestedMoveMergeScore, scene.suggestedMoveMergeScore)
        XCTAssertEqual(app.hasMergeableSuggestedMove, scene.hasMergeableSuggestedMove)
    }
}
#endif
