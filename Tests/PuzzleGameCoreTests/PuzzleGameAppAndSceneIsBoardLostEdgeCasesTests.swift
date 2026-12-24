import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneIsBoardLostEdgeCasesTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 13
    ) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: bestScore ?? score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    private func makeLostCells(size: Int) -> [[Int]] {
        (0..<size).map { r in
            (0..<size).map { c in
                (r + c).isMultiple(of: 2) ? 2 : 4
            }
        }
    }

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingApp, playingScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertFalse(playingApp.isBoardLost)
            XCTAssertFalse(playingScene.isBoardLost)
            XCTAssertEqual(playingScene.isBoardLost, playingApp.assembly.gameViewModel.isBoardLost)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonApp, wonScene) = makeAppAndScene(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(wonApp.isBoardLost)
            XCTAssertFalse(wonScene.isBoardLost)
            XCTAssertEqual(wonScene.isBoardLost, wonApp.assembly.gameViewModel.isBoardLost)

            let (lostApp, lostScene) = makeAppAndScene(cells: makeLostCells(size: n), size: size, score: 512)
            XCTAssertTrue(lostApp.isBoardLost)
            XCTAssertTrue(lostScene.isBoardLost)
            XCTAssertEqual(lostScene.isBoardLost, lostApp.assembly.gameViewModel.isBoardLost)
        }
    }

    func testNoOpMovesAndUndoKeepAppAndSceneLostStateSynchronized() {
        let (app, scene) = makeAppAndScene(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(app.isBoardLost)
        XCTAssertTrue(scene.isBoardLost)
        XCTAssertEqual(scene.isBoardLost, app.assembly.gameViewModel.isBoardLost)

        for direction in [MoveDirection.left, .right, .up, .down] {
            app.assembly.gameViewModel.send(.move(direction))
            XCTAssertTrue(app.isBoardLost)
            XCTAssertTrue(scene.isBoardLost)
            XCTAssertEqual(scene.isBoardLost, app.assembly.gameViewModel.isBoardLost)
        }

        app.assembly.gameViewModel.send(.undo)
        XCTAssertTrue(app.isBoardLost)
        XCTAssertTrue(scene.isBoardLost)
        XCTAssertEqual(scene.isBoardLost, app.assembly.gameViewModel.isBoardLost)
    }

    func testSelectBoardSizeNewGameAndDailyChallengeResetLostStateOnAppAndScene() {
        let (app, scene) = makeAppAndScene(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(app.isBoardLost)
        XCTAssertTrue(scene.isBoardLost)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(app.isBoardLost)
        XCTAssertFalse(scene.isBoardLost)
        XCTAssertEqual(scene.isBoardLost, app.assembly.gameViewModel.isBoardLost)

        let (secondApp, secondScene) = makeAppAndScene(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(secondApp.isBoardLost)
        XCTAssertTrue(secondScene.isBoardLost)

        secondApp.assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(secondApp.isBoardLost)
        XCTAssertFalse(secondScene.isBoardLost)
        XCTAssertEqual(secondScene.isBoardLost, secondApp.assembly.gameViewModel.isBoardLost)

        let (thirdApp, thirdScene) = makeAppAndScene(cells: makeLostCells(size: 4), size: .fourByFour, score: 512)
        XCTAssertTrue(thirdApp.isBoardLost)
        XCTAssertTrue(thirdScene.isBoardLost)

        thirdApp.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(thirdApp.isBoardLost)
        XCTAssertFalse(thirdScene.isBoardLost)
        XCTAssertEqual(thirdScene.isBoardLost, thirdApp.assembly.gameViewModel.isBoardLost)
    }
}
#endif
