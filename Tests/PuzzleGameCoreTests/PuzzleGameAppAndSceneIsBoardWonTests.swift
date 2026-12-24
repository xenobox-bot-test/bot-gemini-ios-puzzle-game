import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneIsBoardWonTests: XCTestCase {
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

    func testPlayingBoardReportsFalse() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }

    func testWonBoardReportsTrue() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 2048)

        XCTAssertTrue(app.isBoardWon)
        XCTAssertTrue(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 500)

        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }

    func testWinMoveUndoAndStartNewGameUpdateAppAndSceneIsBoardWon() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(app.isBoardWon)
        XCTAssertTrue(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertTrue(app.isBoardWon)
        XCTAssertTrue(scene.isBoardWon)
        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertFalse(app.isBoardWon)
        XCTAssertFalse(scene.isBoardWon)
        XCTAssertEqual(scene.isBoardWon, app.assembly.gameViewModel.isBoardWon)
    }
}
#endif
