import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardTotalCellsEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsEmptySingleTileAndFullBoards() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let total = n * n
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScene.boardTotalCells, total)
            XCTAssertEqual(emptyApp.boardTotalCells, total)
            XCTAssertEqual(emptyScene.boardTotalCells, emptyApp.assembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(emptyScene.boardOccupiedCells + emptyScene.boardEmptyCells, emptyScene.boardTotalCells)
            XCTAssertEqual(emptyApp.boardOccupiedCells + emptyApp.boardEmptyCells, emptyApp.boardTotalCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertEqual(singleScene.boardTotalCells, total)
            XCTAssertEqual(singleApp.boardTotalCells, total)
            XCTAssertEqual(singleScene.boardTotalCells, singleApp.assembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(singleScene.boardOccupiedCells + singleScene.boardEmptyCells, singleScene.boardTotalCells)
            XCTAssertEqual(singleApp.boardOccupiedCells + singleApp.boardEmptyCells, singleApp.boardTotalCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size)
            XCTAssertEqual(fullScene.boardTotalCells, total)
            XCTAssertEqual(fullApp.boardTotalCells, total)
            XCTAssertEqual(fullScene.boardTotalCells, fullApp.assembly.gameViewModel.boardTotalCells)
            XCTAssertEqual(fullScene.boardOccupiedCells + fullScene.boardEmptyCells, fullScene.boardTotalCells)
            XCTAssertEqual(fullApp.boardOccupiedCells + fullApp.boardEmptyCells, fullApp.boardTotalCells)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardTotalCellsSynchronizationAndInvariant() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, size: .fourByFour, seed: 13)
        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardOccupiedCells + scene.boardEmptyCells, scene.boardTotalCells)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardTotalCells, app.assembly.gameViewModel.boardTotalCells)
        XCTAssertEqual(app.boardTotalCells, app.assembly.gameViewModel.rootState.boardTotalCells)
        XCTAssertEqual(scene.boardOccupiedCells + scene.boardEmptyCells, scene.boardTotalCells)
        XCTAssertEqual(app.boardOccupiedCells + app.boardEmptyCells, app.boardTotalCells)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardOccupiedCells + scene.boardEmptyCells, scene.boardTotalCells)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardTotalCells, app.assembly.gameViewModel.boardTotalCells)
        XCTAssertEqual(app.boardTotalCells, app.assembly.gameViewModel.rootState.boardTotalCells)
        XCTAssertEqual(scene.boardOccupiedCells + scene.boardEmptyCells, scene.boardTotalCells)
        XCTAssertEqual(app.boardOccupiedCells + app.boardEmptyCells, app.boardTotalCells)
    }
}
#endif
