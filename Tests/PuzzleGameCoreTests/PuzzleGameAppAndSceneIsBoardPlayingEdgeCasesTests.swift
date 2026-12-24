import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneIsBoardPlayingEdgeCasesTests: XCTestCase {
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
            XCTAssertTrue(playingApp.isBoardPlaying)
            XCTAssertTrue(playingScene.isBoardPlaying)
            XCTAssertEqual(playingScene.isBoardPlaying, playingApp.assembly.gameViewModel.isBoardPlaying)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonApp, wonScene) = makeAppAndScene(cells: wonCells, size: size, score: 2048)
            XCTAssertFalse(wonApp.isBoardPlaying)
            XCTAssertFalse(wonScene.isBoardPlaying)
            XCTAssertEqual(wonScene.isBoardPlaying, wonApp.assembly.gameViewModel.isBoardPlaying)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    (r + c).isMultiple(of: 2) ? 2 : 4
                }
            }
            let (lostApp, lostScene) = makeAppAndScene(cells: lostCells, size: size, score: 512)
            XCTAssertFalse(lostApp.isBoardPlaying)
            XCTAssertFalse(lostScene.isBoardPlaying)
            XCTAssertEqual(lostScene.isBoardPlaying, lostApp.assembly.gameViewModel.isBoardPlaying)
        }
    }

    func testWinMoveUndoAndNewGameSynchronizeAppAndSceneIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertFalse(app.isBoardPlaying)
        XCTAssertFalse(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }

    func testSelectBoardSizeAndDailyChallengeResetWonStateToPlaying() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertFalse(app.isBoardPlaying)
        XCTAssertFalse(scene.isBoardPlaying)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }
}
#endif
