import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardFillRatioEdgeCasesTests: XCTestCase {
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
            let total = Double(n * n)
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)
            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScene.boardFillRatio, 0.0, accuracy: 0.0001)
            XCTAssertEqual(emptyApp.boardFillRatio, 0.0, accuracy: 0.0001)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertEqual(singleScene.boardFillRatio, 1.0 / total, accuracy: 0.0001)
            XCTAssertEqual(singleApp.boardFillRatio, 1.0 / total, accuracy: 0.0001)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size)
            XCTAssertEqual(fullScene.boardFillRatio, 1.0, accuracy: 0.0001)
            XCTAssertEqual(fullApp.boardFillRatio, 1.0, accuracy: 0.0001)
        }
    }

    func testSingleEmptyCellRemainingMatchesExpectedRatio() {
        let cells = [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, score: 100)

        XCTAssertEqual(scene.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
        XCTAssertEqual(scene.boardFillRatio, app.assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 15.0 / 16.0, accuracy: 0.0001)
    }

    func testMoveUndoAndStartNewGameKeepBoardFillRatioSynchronized() {
        let cells = [
            [2, 2, 4, 8],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ]
        let (app, scene) = makeAppAndScene(cells: cells, seed: 13)
        XCTAssertEqual(scene.boardFillRatio, 1.0, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 1.0, accuracy: 0.0001)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardFillRatio, app.assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, scene.boardFillRatio, accuracy: 0.0001)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardFillRatio, 1.0, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, 1.0, accuracy: 0.0001)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardFillRatio, app.assembly.gameViewModel.boardFillRatio, accuracy: 0.0001)
        XCTAssertEqual(app.boardFillRatio, scene.boardFillRatio, accuracy: 0.0001)
    }
}
#endif
