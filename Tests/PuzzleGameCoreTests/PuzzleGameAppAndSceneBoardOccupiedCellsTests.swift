import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardOccupiedCellsTests: XCTestCase {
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

    func testEmptyBoardHasZeroOccupiedCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardOccupiedCells, 0)
        XCTAssertEqual(app.boardOccupiedCells, 0)
    }

    func testPartiallyFilledBoardMatchesViewModelOccupiedCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardOccupiedCells, 5)
        XCTAssertEqual(scene.boardOccupiedCells, app.assembly.gameViewModel.boardOccupiedCells)
        XCTAssertEqual(app.boardOccupiedCells, 5)
    }

    func testFullBoardHasAllCellsOccupied() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 200)

        XCTAssertEqual(scene.boardOccupiedCells, 16)
        XCTAssertEqual(app.boardOccupiedCells, 16)
    }
}
#endif
