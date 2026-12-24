import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardStatusTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        bestScore: Int? = nil,
        seed: UInt64 = 7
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

    func testPlayingStatusMatchesGameViewModel() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)
    }

    func testWonStatusMatchesGameViewModel() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 2048)

        XCTAssertEqual(app.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)
    }

    func testLostStatusMatchesGameViewModel() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 500)

        XCTAssertEqual(app.boardStatus, .lost)
        XCTAssertEqual(scene.boardStatus, .lost)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)
    }

    func testWinMoveAndUndoUpdateAppAndSceneBoardStatus() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(app.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, .won)
        XCTAssertEqual(scene.boardStatus, app.assembly.gameViewModel.boardStatus)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(app.boardStatus, .playing)
        XCTAssertEqual(scene.boardStatus, .playing)
        XCTAssertEqual(app.boardStatus, app.assembly.gameViewModel.boardStatus)
    }
}
#endif
