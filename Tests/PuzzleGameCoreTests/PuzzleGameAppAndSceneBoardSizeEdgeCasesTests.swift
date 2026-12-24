import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardSizeEdgeCasesTests: XCTestCase {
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
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            let (emptyApp, emptyScene) = makeAppAndScene(cells: emptyCells, size: size)
            XCTAssertEqual(emptyScene.boardSize, n)
            XCTAssertEqual(emptyApp.boardSize, n)
            XCTAssertEqual(emptyScene.boardSize, emptyApp.assembly.gameViewModel.boardSize)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (singleApp, singleScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertEqual(singleScene.boardSize, n)
            XCTAssertEqual(singleApp.boardSize, n)
            XCTAssertEqual(singleScene.boardSize, singleApp.assembly.gameViewModel.boardSize)

            let fullCells = Array(repeating: Array(repeating: 2, count: n), count: n)
            let (fullApp, fullScene) = makeAppAndScene(cells: fullCells, size: size, score: 256)
            XCTAssertEqual(fullScene.boardSize, n)
            XCTAssertEqual(fullApp.boardSize, n)
            XCTAssertEqual(fullScene.boardSize, fullApp.assembly.gameViewModel.boardSize)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardSizeSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)
        let initialSize = scene.boardSize

        XCTAssertEqual(initialSize, 4)
        XCTAssertEqual(app.boardSize, initialSize)
        XCTAssertEqual(initialSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardSize, 4)
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertEqual(scene.boardSize, initialSize)
        XCTAssertEqual(app.boardSize, initialSize)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardSize, 4)
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)
    }

    func testSelectBoardSizeAndDailyChallengeWithNilSizePreserveCurrentBoardSize() {
        let cells = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        let (app, scene) = makeAppAndScene(cells: cells, size: .fourByFour)
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, 4)

        app.assembly.gameViewModel.send(.selectBoardSize(.fiveByFive))
        XCTAssertEqual(app.boardSize, 5)
        XCTAssertEqual(scene.boardSize, 5)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.startDailyChallenge(date: Date(timeIntervalSince1970: 1_700_000_000), size: nil)
        XCTAssertEqual(app.boardSize, 5)
        XCTAssertEqual(scene.boardSize, 5)
        XCTAssertEqual(scene.boardSize, app.assembly.gameViewModel.boardSize)

        app.assembly.gameViewModel.send(.selectBoardSize(.fourByFour))
        XCTAssertEqual(app.boardSize, 4)
        XCTAssertEqual(scene.boardSize, 4)
        XCTAssertEqual(app.boardSize, app.assembly.gameViewModel.boardSize)
    }
}
#endif
