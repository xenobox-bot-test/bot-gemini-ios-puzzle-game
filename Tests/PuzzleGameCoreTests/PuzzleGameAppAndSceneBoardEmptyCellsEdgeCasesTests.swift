import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardEmptyCellsEdgeCasesTests: XCTestCase {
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
            XCTAssertEqual(emptyScene.boardEmptyCells, total)
            XCTAssertEqual(emptyApp.boardEmptyCells, total)
            XCTAssertEqual(emptyScene.boardEmptyCells, emptyApp.assembly.gameViewModel.boardEmptyCells)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertEqual(singleScene.boardEmptyCells, total - 1)
            XCTAssertEqual(singleApp.boardEmptyCells, total - 1)
            XCTAssertEqual(singleScene.boardEmptyCells, singleApp.assembly.gameViewModel.boardEmptyCells)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size)
            XCTAssertEqual(fullScene.boardEmptyCells, 0)
            XCTAssertEqual(fullApp.boardEmptyCells, 0)
            XCTAssertEqual(fullScene.boardEmptyCells, fullApp.assembly.gameViewModel.boardEmptyCells)
        }
    }

    func testSingleEmptyCellRemainingReportsOne() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 100)

        XCTAssertEqual(scene.boardEmptyCells, 1)
        XCTAssertEqual(app.boardEmptyCells, 1)
        XCTAssertEqual(scene.boardEmptyCells, app.assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(app.boardEmptyCells, app.assembly.gameViewModel.rootState.boardEmptyCells)
    }

    func testMergeMoveUndoAndNewGamePreserveBoardEmptyCellsSynchronization() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, seed: 13)
        XCTAssertEqual(scene.boardEmptyCells, 0)
        XCTAssertEqual(app.boardEmptyCells, 0)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardEmptyCells, app.assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(app.boardEmptyCells, app.assembly.gameViewModel.rootState.boardEmptyCells)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardEmptyCells, 0)
        XCTAssertEqual(app.boardEmptyCells, 0)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardEmptyCells, app.assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(app.boardEmptyCells, app.assembly.gameViewModel.rootState.boardEmptyCells)
    }
}
#endif
