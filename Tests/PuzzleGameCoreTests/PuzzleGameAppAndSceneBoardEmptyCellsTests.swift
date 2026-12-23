import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardEmptyCellsTests: XCTestCase {
    private func makeAppAndScene(cells: [[Int]], score: Int = 0, seed: UInt64 = 7) -> (PuzzleGameApp, PuzzleGameAppScene) {
        let store = InMemoryGameStateStore()
        try? store.save(GameSession(board: GameBoard(cells: cells, score: score), bestScore: score))
        let assembly = PuzzleGameAppAssembly(
            gameStore: store,
            defaultSize: .fourByFour,
            generator: SeededGenerator(seed: seed)
        )
        let app = PuzzleGameApp(assembly: assembly)
        let scene = app.makeScene()
        return (app, scene)
    }

    func testEmptyBoardHasAllCellsEmpty() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardEmptyCells, 16)
        XCTAssertEqual(app.boardEmptyCells, 16)
    }

    func testPartiallyFilledBoardMatchesViewModelEmptyCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardEmptyCells, 11)
        XCTAssertEqual(scene.boardEmptyCells, app.assembly.gameViewModel.boardEmptyCells)
        XCTAssertEqual(app.boardEmptyCells, 11)
    }

    func testFullBoardHasZeroEmptyCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(scene.boardEmptyCells, 0)
        XCTAssertEqual(app.boardEmptyCells, 0)
    }
}
#endif
