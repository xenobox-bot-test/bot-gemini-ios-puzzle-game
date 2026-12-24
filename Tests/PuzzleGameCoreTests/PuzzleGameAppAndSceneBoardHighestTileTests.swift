import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardHighestTileTests: XCTestCase {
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

    func testEmptyBoardReportsZeroHighestTile() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardHighestTile, 0)
        XCTAssertEqual(app.boardHighestTile, 0)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)
    }

    func testPartiallyFilledBoardReportsMaximumTile() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [0, 64, 0, 0],
            [0, 0, 32, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(scene.boardHighestTile, 64)
        XCTAssertEqual(app.boardHighestTile, 64)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)
    }

    func testFiveByFiveBoardReportsHighestTile() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[4][4] = 2048
        cells[0][1] = 512
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive, score: 4000)

        XCTAssertEqual(scene.boardHighestTile, 2048)
        XCTAssertEqual(app.boardHighestTile, 2048)
        XCTAssertEqual(scene.boardHighestTile, app.assembly.gameViewModel.boardHighestTile)
    }
}
#endif
