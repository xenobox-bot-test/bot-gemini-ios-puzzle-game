import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneIsBoardWonEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStates() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingApp, playingScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertFalse(playingApp.isBoardWon)
            XCTAssertFalse(playingScene.isBoardWon)
            XCTAssertEqual(playingScene.isBoardWon, playingApp.assembly.gameViewModel.isBoardWon)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonApp, wonScene) = makeAppAndScene(cells: wonCells, size: size, score: 2048)
            XCTAssertTrue(wonApp.isBoardWon)
            XCTAssertTrue(wonScene.isBoardWon)
            XCTAssertEqual(wonScene.isBoardWon, wonApp.assembly.gameViewModel.isBoardWon)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let (lostApp, lostScene) = makeAppAndScene(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lostApp.isBoardWon)
            XCTAssertFalse(lostScene.isBoardWon)
            XCTAssertEqual(lostScene.isBoardWon, lostApp.assembly.gameViewModel.isBoardWon)
        }
    }

    func testWinMoveUndoAndNewGameSynchronizeAppAndSceneIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(app.isBoardWon)
        XCTAssertTrue(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToNotWon() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertTrue(app.isBoardWon)
        XCTAssertTrue(scene.isBoardWon)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }
}
#endif
