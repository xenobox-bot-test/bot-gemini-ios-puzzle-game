import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardHasMergeableMoveTests: XCTestCase {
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

    func testEmptyBoardReportsNoMergeableMove() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertFalse(scene.boardHasMergeableMove)
        XCTAssertFalse(app.boardHasMergeableMove)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)
    }

    func testAdjacentEqualTilesReportMergeableMove() {
        let (hApp, hScene) = makeAppAndScene(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(hScene.boardHasMergeableMove)
        XCTAssertTrue(hApp.boardHasMergeableMove)
        XCTAssertEqual(hScene.boardHasMergeableMove, hApp.assembly.gameViewModel.boardHasMergeableMove)

        let (vApp, vScene) = makeAppAndScene(cells: [
            [4, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(vScene.boardHasMergeableMove)
        XCTAssertTrue(vApp.boardHasMergeableMove)
        XCTAssertEqual(vScene.boardHasMergeableMove, vApp.assembly.gameViewModel.boardHasMergeableMove)
    }

    func testFullBoardWithoutAdjacentMatchesReportsNoMergeableMove() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertFalse(scene.boardHasMergeableMove)
        XCTAssertFalse(app.boardHasMergeableMove)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)
    }

    func testFiveByFiveBoardMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[2][2] = 8
        cells[2][3] = 8
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive, score: 64)

        XCTAssertTrue(scene.boardHasMergeableMove)
        XCTAssertTrue(app.boardHasMergeableMove)
        XCTAssertEqual(scene.boardHasMergeableMove, app.assembly.gameViewModel.boardHasMergeableMove)
    }
}
#endif
