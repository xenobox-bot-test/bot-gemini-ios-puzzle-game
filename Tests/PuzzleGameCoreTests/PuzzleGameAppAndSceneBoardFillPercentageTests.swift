import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleGameAppAndSceneBoardFillPercentageTests: XCTestCase {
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

    func testEmptyBoardReportsZeroFillPercentage() {
        let (app, scene) = makeAppAndScene(cells: [
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])

        XCTAssertEqual(scene.boardFillPercentage, 0)
        XCTAssertEqual(app.boardFillPercentage, 0)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
    }

    func testHalfFilledBoardReportsFiftyFillPercentage() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 8, 16],
            [32, 64, 128, 256],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 120)

        XCTAssertEqual(scene.boardFillPercentage, 50)
        XCTAssertEqual(app.boardFillPercentage, 50)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
    }

    func testFullBoardReportsHundredFillPercentage() {
        let (app, scene) = makeAppAndScene(cells: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ], score: 300)

        XCTAssertEqual(scene.boardFillPercentage, 100)
        XCTAssertEqual(app.boardFillPercentage, 100)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
    }

    func testFiveByFiveBoardMatchesGameViewModel() {
        var cells = Array(repeating: Array(repeating: 0, count: 5), count: 5)
        cells[0][0] = 2
        cells[2][3] = 4
        let (app, scene) = makeAppAndScene(cells: cells, size: .fiveByFive, score: 16)

        XCTAssertEqual(scene.boardFillPercentage, 8)
        XCTAssertEqual(app.boardFillPercentage, 8)
        XCTAssertEqual(scene.boardFillPercentage, app.assembly.gameViewModel.boardFillPercentage)
    }
}
#endif
