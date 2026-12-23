import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardOccupancyFlagsEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertTrue(emptyScene.isBoardEmpty)
            XCTAssertFalse(emptyScene.isBoardFull)
            XCTAssertTrue(emptyApp.isBoardEmpty)
            XCTAssertFalse(emptyApp.isBoardFull)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertFalse(singleScene.isBoardEmpty)
            XCTAssertFalse(singleScene.isBoardFull)
            XCTAssertFalse(singleApp.isBoardEmpty)
            XCTAssertFalse(singleApp.isBoardFull)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size)
            XCTAssertFalse(fullScene.isBoardEmpty)
            XCTAssertTrue(fullScene.isBoardFull)
            XCTAssertFalse(fullApp.isBoardEmpty)
            XCTAssertTrue(fullApp.isBoardFull)
        }
    }

    func testSingleEmptyCellRemainingReportsNotFull() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 100)

        XCTAssertFalse(scene.isBoardEmpty)
        XCTAssertFalse(scene.isBoardFull)
        XCTAssertFalse(app.isBoardEmpty)
        XCTAssertFalse(app.isBoardFull)
    }

    func testMoveUndoAndStartNewGameKeepOccupancyFlagsSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, seed: 13)
        XCTAssertTrue(scene.isBoardFull)
        XCTAssertFalse(scene.isBoardEmpty)
        XCTAssertTrue(app.isBoardFull)
        XCTAssertFalse(app.isBoardEmpty)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.isBoardFull, app.assembly.gameViewModel.isBoardFull)
        XCTAssertEqual(scene.isBoardEmpty, app.assembly.gameViewModel.isBoardEmpty)
        XCTAssertEqual(app.isBoardFull, scene.isBoardFull)
        XCTAssertEqual(app.isBoardEmpty, scene.isBoardEmpty)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertTrue(scene.isBoardFull)
        XCTAssertFalse(scene.isBoardEmpty)
        XCTAssertTrue(app.isBoardFull)
        XCTAssertFalse(app.isBoardEmpty)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.isBoardFull, app.assembly.gameViewModel.isBoardFull)
        XCTAssertEqual(scene.isBoardEmpty, app.assembly.gameViewModel.isBoardEmpty)
        XCTAssertEqual(app.isBoardFull, scene.isBoardFull)
        XCTAssertEqual(app.isBoardEmpty, scene.isBoardEmpty)
    }
}
#endif
