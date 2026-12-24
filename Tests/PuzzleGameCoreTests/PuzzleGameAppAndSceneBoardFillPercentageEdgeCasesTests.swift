import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardFillPercentageEdgeCasesTests: XCTestCase {
    private func makeAppAndScene(
        cells: [[Int]],
        size: BoardSizeOption = .fourByFour,
        score: Int = 0,
        seed: UInt64 = 13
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
            XCTAssertEqual(emptyScene.boardFillPercentage, 0)
            XCTAssertEqual(emptyApp.boardFillPercentage, 0)
            XCTAssertEqual(emptyScene.boardFillPercentage, emptyApp.assembly.gameViewModel.boardFillPercentage)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            let expectedSingle = Int(((1.0 / Double(total)) * 100.0).rounded())
            XCTAssertEqual(singleScene.boardFillPercentage, expectedSingle)
            XCTAssertEqual(singleApp.boardFillPercentage, expectedSingle)
            XCTAssertEqual(singleScene.boardFillPercentage, singleApp.assembly.gameViewModel.boardFillPercentage)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScene.boardFillPercentage, 100)
            XCTAssertEqual(fullApp.boardFillPercentage, 100)
            XCTAssertEqual(fullScene.boardFillPercentage, fullApp.assembly.gameViewModel.boardFillPercentage)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardFillPercentageSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertEqual(scene.boardFillPercentage, 25)
        XCTAssertEqual(app.boardFillPercentage, 25)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
        XCTAssertEqual(app.boardFillPercentage, app.assembly.gameViewModel.rootState.boardFillPercentage)
        XCTAssertGreaterThanOrEqual(scene.boardFillPercentage, 0)
        XCTAssertLessThanOrEqual(scene.boardFillPercentage, 100)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardFillPercentage, 25)
        XCTAssertEqual(app.boardFillPercentage, 25)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
        XCTAssertEqual(app.boardFillPercentage, app.assembly.gameViewModel.rootState.boardFillPercentage)
        XCTAssertGreaterThan(scene.boardFillPercentage, 0)
    }
}
#endif
