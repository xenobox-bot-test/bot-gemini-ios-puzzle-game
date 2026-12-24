import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardScoreEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsZeroAndHighScoreBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (zeroApp, zeroScene) = makeAppAndScene(cells: emptyCells, size: size, score: 0, bestScore: 100)
            XCTAssertEqual(zeroApp.boardScore, 0)
            XCTAssertEqual(zeroScene.boardScore, 0)
            XCTAssertEqual(zeroScene.boardScore, zeroApp.assembly.gameViewModel.boardScore)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (scoredApp, scoredScene) = makeAppAndScene(cells: fullCells, size: size, score: 2048, bestScore: 4096)
            XCTAssertEqual(scoredApp.boardScore, 2048)
            XCTAssertEqual(scoredScene.boardScore, 2048)
            XCTAssertEqual(scoredScene.boardScore, scoredApp.assembly.gameViewModel.boardScore)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveAppAndSceneBoardScoreSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        let initialScore = scene.boardScore

        XCTAssertEqual(initialScore, 0)
        XCTAssertEqual(app.boardScore, initialScore)
        XCTAssertEqual(initialScore, app.assembly.gameViewModel.boardScore)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.boardScore, 16)
        XCTAssertEqual(scene.boardScore, 16)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardScore, initialScore)
        XCTAssertEqual(scene.boardScore, initialScore)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(app.boardScore, 0)
        XCTAssertEqual(scene.boardScore, 0)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)
    }

    func testSelectBoardSizeAndDailyChallengeResetAppAndSceneBoardScoreToZero() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, size: .fourByFour, score: 512)
        XCTAssertEqual(app.boardScore, 512)
        XCTAssertEqual(scene.boardScore, 512)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.boardScore, 0)
        XCTAssertEqual(scene.boardScore, 0)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(app.boardScore, 0)
        XCTAssertEqual(scene.boardScore, 0)
        XCTAssertEqual(scene.boardScore, app.assembly.gameViewModel.boardScore)
    }
}
#endif
