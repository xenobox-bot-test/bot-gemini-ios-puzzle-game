import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardHighestTileEdgeCasesTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 7
    ) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: size,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testAllBoardSizeOptionsEmptySingleTileAndDuplicateMaxTile() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScene.boardHighestTile, 0)
            XCTAssertEqual(emptyApp.boardHighestTile, 0)
            XCTAssertEqual(emptyScene.boardHighestTile, emptyApp.assembly.gameViewModel.boardHighestTile)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertEqual(singleScene.boardHighestTile, 2)
            XCTAssertEqual(singleApp.boardHighestTile, 2)
            XCTAssertEqual(singleScene.boardHighestTile, singleApp.assembly.gameViewModel.boardHighestTile)

            var duplicateMaxCells = emptyCells
            duplicateMaxCells[0][0] = 128
            duplicateMaxCells[n - 1][n - 1] = 128
            duplicateMaxCells[1][1] = 64
            let (duplicateMaxApp, duplicateMaxScene) = makeAppAndScene(cells: duplicateMaxCells, size: size)
            XCTAssertEqual(duplicateMaxScene.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxApp.boardHighestTile, 128)
            XCTAssertEqual(duplicateMaxScene.boardHighestTile, duplicateMaxApp.assembly.gameViewModel.boardHighestTile)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHighestTileSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [4, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(scene.boardHighestTile, 8)
        XCTAssertEqual(app.boardHighestTile, 8)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardHighestTile, 16)
        XCTAssertEqual(app.boardHighestTile, 16)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)
        XCTAssertEqual(app.boardHighestTile, app.assembly.gameViewModel.rootState.boardHighestTile)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardHighestTile, 8)
        XCTAssertEqual(app.boardHighestTile, 8)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)
        XCTAssertEqual(app.boardHighestTile, app.assembly.gameViewModel.rootState.boardHighestTile)
        XCTAssertGreaterThan(scene.boardHighestTile, 0)
    }
}
#endif
