import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneIsBoardPlayingTests: XCTestCase {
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

    func testPlayingBoardReportsTrue() {
        let cells = [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }

    func testWonBoardReportsFalse() {
        let cells = [
            [2048, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 2048)

        XCTAssertFalse(app.isBoardPlaying)
        XCTAssertFalse(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }

    func testLostBoardReportsFalse() {
        let cells = [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [2, 4, 8, 16],
            [32, 64, 128, 256]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 500)

        XCTAssertFalse(app.isBoardPlaying)
        XCTAssertFalse(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }

    func testWinMoveAndUndoUpdateAppAndSceneIsBoardPlaying() {
        let cells = [
            [1024, 1024, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 0)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertFalse(app.isBoardPlaying)
        XCTAssertFalse(scene.isBoardPlaying)
        XCTAssertEqual(scene.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertTrue(app.isBoardPlaying)
        XCTAssertTrue(scene.isBoardPlaying)
        XCTAssertEqual(app.isBoardPlaying, app.assembly.gameViewModel.isBoardPlaying)
    }
}
#endif
