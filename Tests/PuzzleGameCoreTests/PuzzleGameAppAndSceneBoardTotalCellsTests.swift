import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardTotalCellsTests: XCTestCase {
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

    func testFourByFourBoardReportsSixteenTotalCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardTotalCells, app.assembly.gameViewModel.boardTotalCells)
    }

    func testFiveByFiveBoardReportsTwentyFiveTotalCells() {
        let cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive)

        XCTAssertEqual(scene.boardTotalCells, 25)
        XCTAssertEqual(app.boardTotalCells, 25)
        XCTAssertEqual(scene.boardTotalCells, app.assembly.gameViewModel.boardTotalCells)
    }

    func testPartiallyFilledBoardMatchesOccupiedPlusEmptyCells() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [0, 32, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardTotalCells, 16)
        XCTAssertEqual(app.boardTotalCells, 16)
        XCTAssertEqual(scene.boardOccupiedCells + scene.boardEmptyCells, scene.boardTotalCells)
        XCTAssertEqual(app.boardOccupiedCells + app.boardEmptyCells, app.boardTotalCells)
    }
}
#endif
