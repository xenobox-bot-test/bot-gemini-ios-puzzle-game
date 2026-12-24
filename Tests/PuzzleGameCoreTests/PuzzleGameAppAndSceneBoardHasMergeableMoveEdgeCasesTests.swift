import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardHasMergeableMoveEdgeCasesTests: XCTestCase {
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

    func testAllBoardSizeOptionsSingleNonAdjacentCornerAdjacentAndCheckerboard() {
        for size in BoardSizeOption.allCases {
            let n = size.rawValue
            let emptyCells = Array(repeating: Array(repeating: 0, count: n), count: n)

            var singleCells = emptyCells
            singleCells[0][0] = 2
            let (sApp, sScene) = makeAppAndScene(cells: singleCells, size: size)
            XCTAssertFalse(sScene.boardHasMergeableMove)
            XCTAssertFalse(sApp.boardHasMergeableMove)
            XCTAssertEqual(sScene.boardHasMergeableMove, sApp.assembly.gameViewModel.boardHasMergeableMove)

            var nonAdjacentCells = emptyCells
            nonAdjacentCells[0][0] = 16
            nonAdjacentCells[n - 1][n - 1] = 16
            let (naApp, naScene) = makeAppAndScene(cells: nonAdjacentCells, size: size)
            XCTAssertFalse(naScene.boardHasMergeableMove)
            XCTAssertFalse(naApp.boardHasMergeableMove)
            XCTAssertEqual(naScene.boardHasMergeableMove, naApp.assembly.gameViewModel.boardHasMergeableMove)

            var cornerHorizontalCells = emptyCells
            cornerHorizontalCells[n - 1][n - 2] = 32
            cornerHorizontalCells[n - 1][n - 1] = 32
            let (chApp, chScene) = makeAppAndScene(cells: cornerHorizontalCells, size: size)
            XCTAssertTrue(chScene.boardHasMergeableMove)
            XCTAssertTrue(chApp.boardHasMergeableMove)
            XCTAssertEqual(chScene.boardHasMergeableMove, chApp.assembly.gameViewModel.boardHasMergeableMove)

            var cornerVerticalCells = emptyCells
            cornerVerticalCells[n - 2][n - 1] = 64
            cornerVerticalCells[n - 1][n - 1] = 64
            let (cvApp, cvScene) = makeAppAndScene(cells: cornerVerticalCells, size: size)
            XCTAssertTrue(cvScene.boardHasMergeableMove)
            XCTAssertTrue(cvApp.boardHasMergeableMove)
            XCTAssertEqual(cvScene.boardHasMergeableMove, cvApp.assembly.gameViewModel.boardHasMergeableMove)

            var checkerboardCells = emptyCells
            for row in 0..<n {
                for column in 0..<n {
                    checkerboardCells[row][column] = (row + column) % 2 == 0 ? 2 : 4
                }
            }
            let (cbApp, cbScene) = makeAppAndScene(cells: checkerboardCells, size: size, score: 256)
            XCTAssertFalse(cbScene.boardHasMergeableMove)
            XCTAssertFalse(cbApp.boardHasMergeableMove)
            XCTAssertEqual(cbScene.boardHasMergeableMove, cbApp.assembly.gameViewModel.boardHasMergeableMove)
        }
    }

    func testMergeMoveUndoAndNewGamePreserveBoardHasMergeableMoveSynchronization() {
        let cells = [
            [8, 8, 4, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]
        let (app, scene) = makeAppAndScene(cells: cells)

        XCTAssertTrue(scene.boardHasMergeableMove)
        XCTAssertTrue(app.boardHasMergeableMove)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)

        app.assembly.gameViewModel.send(.move(.left))
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)
        XCTAssertEqual(app.boardHasMergeableMove, app.assembly.gameViewModel.rootState.boardHasMergeableMove)

        app.assembly.gameViewModel.send(.undo)
        XCTAssertTrue(scene.boardHasMergeableMove)
        XCTAssertTrue(app.boardHasMergeableMove)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)

        app.assembly.gameViewModel.send(.startNewGame)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)
        XCTAssertEqual(app.boardHasMergeableMove, app.assembly.gameViewModel.rootState.boardHasMergeableMove)
    }
}
#endif
