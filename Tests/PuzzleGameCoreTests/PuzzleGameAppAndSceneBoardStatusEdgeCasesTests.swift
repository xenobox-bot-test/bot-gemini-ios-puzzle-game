import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardStatusEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsPlayingWonAndLostStatuses() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (playingApp, playingScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(playingApp.boardStatus, .playing)
            XCTAssertEqual(playingScene.boardStatus, .playing)
            XCTAssertEqual(playingScene.boardStatus, playingApp.assembly.gameViewModel.boardStatus)

            var wonCells = emptyCells
            wonCells[0][0] = 2048
            let (wonApp, wonScene) = makeAppAndScene(cells: wonCells, size: size, score: 2048)
            XCTAssertEqual(wonApp.boardStatus, .won)
            XCTAssertEqual(wonScene.boardStatus, .won)
            XCTAssertEqual(wonScene.boardStatus, wonApp.assembly.gameViewModel.boardStatus)

            let lostCells = (0..<n).map { r in
                (0..<n).map { c in
                    ((r + c) % 2 == 0) ? 2 : 4
                }
            }
            let (lostApp, lostScene) = makeAppAndScene(cells: lostCells, size: size, score: 512)
            XCTAssertEqual(lostApp.boardStatus, .lost)
            XCTAssertEqual(lostScene.boardStatus, .lost)
            XCTAssertEqual(lostScene.boardStatus, lostApp.assembly.gameViewModel.boardStatus)
        }
    }

    func testWinMoveUndoAndNewGamePreserveAppAndSceneBoardStatusSynchronization() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)
    }

    func testSelectBoardSizeAndDailyChallengeResetAppAndSceneBoardStatusToPlaying() {
        let wonCells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: wonCells, size: .fourByFour, score: 2048)
        XCTAssertEqual(app.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, .won)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)
    }
}
#endif
